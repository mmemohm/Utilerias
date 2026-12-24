#!/usr/bin/env python3
"""
find_callers.py

Busca archivos .sql que llaman directa o indirectamente a un procedimiento objetivo
por ejemplo: CUENTASAHOMOVSALT

Salida:
 - report.txt con la lista de archivos y las cadenas de llamada (caller -> ... -> target)
 - opcional: callgraph.dot para visualizar el grafo en Graphviz

Uso:
 python find_callers.py --root "c:\\workspace\\SPS" --target CUENTASAHOMOVSALT --out report.txt --dot callgraph.dot

"""
import argparse
import os
import re
import sys
from collections import defaultdict, deque


def strip_sql_comments(s: str) -> str:
    # elimina comentarios -- y /* */
    s = re.sub(r"--.*?$", "", s, flags=re.MULTILINE)
    s = re.sub(r"/\*.*?\*/", "", s, flags=re.DOTALL)
    return s


def find_proc_definitions_and_calls(root):
    proc_to_files = defaultdict(list)  # proc_name -> [filepaths]
    file_to_procs = defaultdict(list)  # filepath -> [proc_names]
    calls_in_file = defaultdict(list)  # filepath -> [callee_names]

    create_proc_re = re.compile(r"CREATE\s+(?:DEFINER\s*=\s*`[^`]+`@`[^`]+`\s*)?PROCEDURE\s+`?([A-Za-z0-9_]+)`?", re.IGNORECASE)
    call_re = re.compile(r"\bCALL\s+`?([A-Za-z0-9_]+)`?\s*\(", re.IGNORECASE)
    exec_re = re.compile(r"\bEXEC(?:UTE)?\s+`?([A-Za-z0-9_]+)`?\b", re.IGNORECASE)

    for dirpath, dirnames, filenames in os.walk(root):
        for fn in filenames:
            if not fn.lower().endswith('.sql'):
                continue
            path = os.path.join(dirpath, fn)
            try:
                with open(path, 'r', encoding='utf-8', errors='ignore') as f:
                    text = f.read()
            except Exception as e:
                print(f"No pude leer {path}: {e}", file=sys.stderr)
                continue

            text_nocom = strip_sql_comments(text)

            # buscar definiciones de procedimientos
            for m in create_proc_re.finditer(text_nocom):
                name = m.group(1).upper()
                proc_to_files[name].append(path)
                file_to_procs[path].append(name)

            # buscar llamadas CALL(...) y EXEC ...
            callees = set()
            for m in call_re.finditer(text_nocom):
                callees.add(m.group(1).upper())
            for m in exec_re.finditer(text_nocom):
                callees.add(m.group(1).upper())

            # guardar llamadas
            if callees:
                calls_in_file[path] = sorted(callees)

    return proc_to_files, file_to_procs, calls_in_file


def build_graph(proc_to_files, file_to_procs, calls_in_file):
    # representamos nodos como nombres en mayúsculas para procedimientos y rutas de archivo para scripts sin proc
    # Para archivos que definen un proc, usaremos el nombre del proc como el nodo 'caller' (si hay varios procs en un archivo
    # se crearán múltiples nodos callers).

    graph = defaultdict(set)  # caller -> set(callees)
    node_to_files = defaultdict(set)  # node name -> set(filepaths)

    # mapear proc nodes to their files
    for proc, files in proc_to_files.items():
        for f in files:
            node_to_files[proc].add(f)

    # ahora para cada file con llamadas, construir edges desde su proc(s) si existen, sino desde el file path
    for f, callees in calls_in_file.items():
        callers = file_to_procs.get(f)
        if callers:
            for caller in callers:
                for callee in callees:
                    graph[caller].add(callee)
        else:
            # usar la ruta de archivo como nodo
            file_node = f
            node_to_files[file_node].add(f)
            for callee in callees:
                graph[file_node].add(callee)

    return graph, node_to_files


def invert_graph(graph):
    inv = defaultdict(set)
    for a, bs in graph.items():
        for b in bs:
            inv[b].add(a)
    return inv


def find_ancestors(graph, target):
    # queremos todos los nodos que llegan al target (directa o indirectamente)
    inv = invert_graph(graph)
    visited = set()
    q = deque([target])
    while q:
        cur = q.popleft()
        for parent in inv.get(cur, []):
            if parent not in visited:
                visited.add(parent)
                q.append(parent)
    return visited


def shortest_path(graph, start, goal):
    # BFS para la ruta corta start -> goal
    q = deque([[start]])
    seen = {start}
    while q:
        path = q.popleft()
        node = path[-1]
        if node == goal:
            return path
        for nbr in graph.get(node, []):
            if nbr not in seen:
                seen.add(nbr)
                q.append(path + [nbr])
    return None


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--root', default='.', help='carpeta raíz a escanear (por defecto: .)')
    p.add_argument('--target', default='CUENTASAHOMOVSALT', help='procedimiento objetivo (sin .sql)')
    p.add_argument('--out', default='report.txt', help='archivo de salida para el reporte')
    p.add_argument('--dot', default=None, help='si se pasa, genera graphviz DOT en este archivo')
    p.add_argument('--tree-out', default=None, help='si se pasa, genera un árbol de llamados en este archivo')
    args = p.parse_args()

    root = os.path.abspath(args.root)
    target = args.target.upper()

    print(f"Escaneando .sql en: {root}")
    proc_to_files, file_to_procs, calls_in_file = find_proc_definitions_and_calls(root)
    graph, node_to_files = build_graph(proc_to_files, file_to_procs, calls_in_file)

    if args.dot:
        try:
            with open(args.dot, 'w', encoding='utf-8') as f:
                f.write('digraph callgraph {\n')
                for a, bs in graph.items():
                    a_label = a.replace('"', '\\"')
                    for b in bs:
                        b_label = b.replace('"', '\\"')
                        f.write(f'  "{a_label}" -> "{b_label}";\n')
                f.write('}\n')
            print(f"DOT guardado en {args.dot}")
        except Exception as e:
            print(f"No pude escribir DOT: {e}", file=sys.stderr)

    # Si target es un archivo path en node_to_files, se puede usar; pero normalmente es nombre de proc
    # hallar todos los ancestros
    ancestors = find_ancestors(graph, target)

    # también el propio target puede aparecer como file node; incluir archivos que contengan el proc
    report_lines = []
    report_lines.append(f"Target: {target}\n")

    if target in node_to_files:
        report_lines.append(f"El nombre objetivo aparece en estos archivos (definiciones):")
        for f in sorted(node_to_files[target]):
            report_lines.append(f"  {f}")
        report_lines.append("")

    if not ancestors:
        report_lines.append("No se encontraron llamadores (directos o indirectos) en el grafo generado.")
    else:
        report_lines.append(f"Se encontraron {len(ancestors)} nodos que llaman directa o indirectamente a {target}:\n")
        # para cada ancestor mostrar una ruta corta ancestor -> ... -> target
        for anc in sorted(ancestors):
            path = shortest_path(graph, anc, target)
            if path:
                # mapear nodos a archivos cuando sea posible
                files_for_node = node_to_files.get(anc, None)
                if files_for_node:
                    file_list = sorted(files_for_node)
                    file_label = file_list[0] if file_list else anc
                else:
                    file_label = anc
                report_lines.append(f"- Nodo: {anc}  (ej. archivo: {file_label})")
                report_lines.append("  Ruta: " + " -> ".join(path))
            else:
                report_lines.append(f"- Nodo: {anc}  (ruta no encontrada al target)")

    # además listar las llamadas directas: archivos que contienen CALL <target>
    direct_callers = []
    for f, callees in calls_in_file.items():
        if target in callees:
            direct_callers.append(f)
    if direct_callers:
        report_lines.append("")
        report_lines.append("Llamadas directas (archivos con CALL {0}(...):".format(target))
        for f in sorted(direct_callers):
            report_lines.append(f"  {f}")

    # escribir reporte
    try:
        with open(args.out, 'w', encoding='utf-8') as of:
            of.write('\n'.join(report_lines))
        print(f"Reporte escrito en {args.out}")
    except Exception as e:
        print(f"No pude escribir reporte: {e}", file=sys.stderr)

    # imprimir resumen en consola
    print('\n'.join(report_lines[:200]))

    # generar árbol opcional
    if args.tree_out:
        try:
            inv = invert_graph(graph)

            # heurística para obtener el módulo desde un nombre de nodo (proc name o file path)
            def module_name(node):
                # si es una ruta de archivo, usar el nombre base
                base = os.path.basename(node) if os.path.sep in node else node
                name = base
                # quitar extensión si la hubiera
                if name.lower().endswith('.sql'):
                    name = name[:-4]
                # sufijos comunes a eliminar para obtener el módulo
                suffixes = ['WSPRO', 'WSPRO', 'PRO', 'ACT', 'ALT', 'BAJ', 'CON', 'REP', 'VAL', 'CUR', 'SQL']
                changed = True
                while changed:
                    changed = False
                    for s in suffixes:
                        if name.endswith(s) and len(name) > len(s):
                            name = name[: -len(s)]
                            changed = True
                return name or node

            # colección módulo -> list(nodos)
            modules = defaultdict(list)
            ancestors = find_ancestors(graph, target)
            for anc in sorted(ancestors):
                mod = module_name(anc)
                modules[mod].append(anc)

            # ordenar nodos por profundidad (distancia al target) luego por nombre
            def depth_of(node):
                p = shortest_path(graph, node, target)
                return len(p) - 1 if p else 999

            for mod in modules:
                modules[mod].sort(key=lambda n: (depth_of(n), n))

            with open(args.tree_out, 'w', encoding='utf-8') as tf:
                tf.write(target + '\n')
                for i, mod in enumerate(sorted(modules.keys())):
                    is_last_mod = (i == len(modules) - 1)
                    mod_prefix = '└─ ' if is_last_mod else '├─ '
                    tf.write(f"{mod_prefix}Módulo: {mod}\n")
                    nodes = modules[mod]
                    for j, node in enumerate(nodes):
                        is_last_node = (j == len(nodes) - 1)
                        node_prefix = '   └─ ' if is_last_mod else '   ├─ '
                        # ejemplo de archivo
                        files_for_node = node_to_files.get(node)
                        file_label = sorted(files_for_node)[0] if files_for_node else ''
                        p = shortest_path(graph, node, target)
                        depth = len(p) - 1 if p else -1
                        if depth == 1:
                            tag = 'llamador directo'
                        elif depth > 1:
                            tag = f'llamador indirecto nivel {depth}'
                        else:
                            tag = 'ruta desconocida'
                        tf.write(f"{node_prefix}{node} [{file_label}] ({tag})\n")
                        # escribir ruta completa indentada
                        if p:
                            route_prefix = '       '
                            tf.write(route_prefix + 'Ruta: ' + ' -> '.join(p) + '\n')

            print(f"Árbol agrupado por módulo escrito en {args.tree_out}")
        except Exception as e:
            print(f"No pude escribir árbol: {e}", file=sys.stderr)


if __name__ == '__main__':
    main()
