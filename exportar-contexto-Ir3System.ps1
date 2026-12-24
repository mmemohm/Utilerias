# ============================================================
# EXPORTADOR DE CONTEXTO PARA IA - PROYECTO IR3
# ============================================================

$ProjectRoot = "C:\workspace\IR3"
$OutputFile  = "C:\workspace\System_CONTEXT_IR3.md"

# Normalizar ruta raiz
if (Test-Path -Path $ProjectRoot) {
    $ProjectRoot = (Get-Item -Path$ProjectRoot).FullName.TrimEnd("\", "/")
}

# ============================================================
# EXTENSIONES Y ARCHIVOS INCLUIDOS
# ============================================================

$IncludeExtensions = @(
    ".ts", ".tsx", ".js", ".jsx", ".css", ".scss", ".sass", ".less", ".html",
    ".java", ".properties", ".yml", ".yaml", ".sql", ".json", ".xml",
    ".gradle", ".kts", ".md",".jrxml",".yml"
)

$IncludeFileNames = @(
    "package.json", "package-lock.json", "pom.xml", "build.gradle", "build.gradle.kts",
    "settings.gradle", "settings.gradle.kts", "Dockerfile", "docker-compose.yml",
    "docker-compose.yaml", "application.properties", "application.yml", "application.yaml",
    "openapi-config.json", "openapitools.json", "vite.config.ts", "vite.config.js",
    "tsconfig.json", "tsconfig.app.json", "tsconfig.node.json", "README.md","main_ir3.yml",
    "main_ir3system.yml"
)

$ExcludeDirectories = @(
    "node_modules", "dist", "build", "target", ".git", ".idea",
    ".vs", ".gradle", "coverage", "out", "bin", "obj", ".settings", ".classpath",
    ".next", ".cache", "vendor", "tmp", "temp", "test", "node", "docs",
    "static" , ""
)

$ExcludeFiles = @(
    "*.pem", "*.key", "*.p12", "*.pfx", "*.jks",
    "*.keystore", "*.jar", "*.war", "*.class", "*.log", "*.tmp", "*.temp",
    "*.exe", "*.dll", "*.DS_Store"
)

# ============================================================
# FUNCIONES
# ============================================================

function Get-RelativePath {
    param (
        [string]$FullPath
    )
    if ([string]::IsNullOrWhiteSpace($FullPath)) { return "" }
    
    if ($FullPath.StartsWith($ProjectRoot, [System.StringComparison]::OrdinalIgnoreCase)) {$Rel = $FullPath.Substring($ProjectRoot.Length)
        return $Rel.TrimStart("\", "/")
    }
    return $FullPath
}

function Get-ProjectFiles {
    param (
        [string]$CurrentPath
    )

    $Items = Get-ChildItem -Path $CurrentPath -ErrorAction SilentlyContinue

    foreach ($Item in $Items) {
        if ($null -eq $Item) { continue }

        if ($Item.PSIsContainer) {
            if ($Item.Attributes -match "ReparsePoint") { continue }
            if ($ExcludeDirectories -contains $Item.Name) { continue }
            
            Get-ProjectFiles -CurrentPath $Item.FullName
        }
        else {
            $IsExcluded =$false
            foreach ($Pattern in $ExcludeFiles) {
                if ($Item.Name -like $Pattern) {
                    $IsExcluded =$true
                    break
                }
            }
            if ($IsExcluded) { continue }

            $Ext = if ($null -ne $Item.Extension) {$Item.Extension.ToLower() } else { "" }
            if (($IncludeExtensions -contains $Ext) -or ($IncludeFileNames -contains $Item.Name)) {$Item
            }
        }
    }
}

function Get-ProjectDirectories {
    param (
        [string]$CurrentPath
    )

    $Items = Get-ChildItem -Path $CurrentPath -Directory -ErrorAction SilentlyContinue

    foreach ($Item in $Items) {
        if ($null -eq $Item) { continue }
        if ($Item.Attributes -match "ReparsePoint") { continue }
        if ($ExcludeDirectories -contains $Item.Name) { continue }$Item
        Get-ProjectDirectories -CurrentPath $Item.FullName
    }
}

function Get-Language {
    param (
        $File
    )
    if ($null -eq$File -or $null -eq$File.Extension) { return "text" }
    
    $Ext =$File.Extension.ToString().ToLower()

    switch ($Ext) {
        ".java"       { return "java" }
        ".ts"         { return "typescript" }
        ".tsx"        { return "tsx" }
        ".js"         { return "javascript" }
        ".jrxml"      { return "reportes" }
        ".jsx"        { return "jsx" }
        ".css"        { return "css" }
        ".scss"       { return "scss" }
        ".sass"       { return "sass" }
        ".less"       { return "less" }
        ".html"       { return "html" }
        ".json"       { return "json" }
        ".xml"        { return "xml" }
        ".sql"        { return "sql" }
        ".yml"        { return "yml" }
        ".yaml"       { return "yaml" }
        ".properties" { return "properties" }
        ".gradle"     { return "gradle" }
        ".kts"        { return "kotlin" }
        ".md"         { return "markdown" }
        default       { return "text" }
    }
}

function Get-Category {
    param (
        [string]$RelativePath
    )
    if ([string]::IsNullOrWhiteSpace($RelativePath)) { return "Other" }
    $Path =$RelativePath.Replace("\", "/")

    if ($Path -match "^frontend/") {
        if ($Path -match "/components?/") { return "Frontend / Components" }
        if ($Path -match "/pages?/")      { return "Frontend / Pages" }
        if ($Path -match "/services?/")   { return "Frontend / Services" }
        if ($Path -match "/hooks?/")      { return "Frontend / Hooks" }
        if ($Path -match "/types?/")      { return "Frontend / Types" }
        if ($Path -match "/utils?/")      { return "Frontend / Utils" }
        if ($Path -match "/openapi/")     { return "Frontend / OpenAPI" }
        if ($Path -match "/public/")      { return "Frontend / Public" }
        if ($Path -match "/workflows/")   { return "Global / workflows" }
        if ($Path -match "/BD/")          { return "Global / BD" }
        return "Frontend"
    }

    if ($Path -match "^ir3-backend/") {
        if ($Path -match "/controller(s)?/")          { return "Backend / Controllers" }
        if ($Path -match "/service(s)?/")             { return "Backend / Services" }
        if ($Path -match "/repository|/repositories/"){ return "Backend / Repositories" }
        if ($Path -match "/dto/")                     { return "Backend / DTOs" }
        if ($Path -match "/entity|/entities/")        { return "Backend / Entities" }
        if ($Path -match "/model|/models/")           { return "Backend / Models" }
        if ($Path -match "/config/")                  { return "Backend / Configuration" }
        if ($Path -match "/exception|/exceptions/")   { return "Backend / Exceptions" }
        if ($Path -match "/security/")                { return "Backend / Security" }
        if ($Path -match "/mapper|/mappers/")         { return "Backend / Mappers" }
        if ($Path -match "/resources/")               { return "Backend / Resources" }
        if ($Path -match "/reports/")                 { return "Backend / Reports" }
        return "Backend"
    }

    if ($Path -match "\.sql$") { return "Database / SQL" }

    if ($Path -match "package\.json|pom\.xml|vite\.config|tsconfig|openapi|application\.(properties|yml|yaml)") {
        return "Configuration"
    }

    return "Other"
}

# ============================================================
# EJECUCION PRINCIPAL
# ============================================================

Clear-Host
Write-Host "============================================================"
Write-Host "       EXPORTADOR DE CONTEXTO PARA INTELIGENCIA IA"
Write-Host "============================================================"
Write-Host ""

if (-not (Test-Path -Path $ProjectRoot)) {
    Write-Host "ERROR: No existe la ruta del proyecto: $ProjectRoot" -ForegroundColor Red
    exit 1
}

Write-Host "Buscando archivos validos..."

$Files = Get-ProjectFiles -CurrentPath $ProjectRoot | Sort-Object -Property FullName

Write-Host "Archivos validos encontrados: $($Files.Count)"
Write-Host ""

$Utf8Encoding = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList $false
$Writer = New-Object -TypeName System.IO.StreamWriter -ArgumentList $OutputFile, $false,$Utf8Encoding

try {
    # ENCABEZADO
    $Writer.WriteLine("# CONTEXTO COMPLETO DEL PROYECTO IR3")
    $Writer.WriteLine("")
    $Writer.WriteLine("Archivo generado automaticamente para utilizar como contexto en una IA.")
    $Writer.WriteLine("")
    $Writer.WriteLine("## Informacion del proyecto")
    $Writer.WriteLine("Proyecto: IR3")
    $Writer.WriteLine("Ruta: $ProjectRoot")
    $Writer.WriteLine("Fecha: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
    $Writer.WriteLine("")
    $Writer.WriteLine("---")

    # ARQUITECTURA
    $Writer.WriteLine("# ARQUITECTURA DEL SISTEMA")
    $Writer.WriteLine("")
    $Writer.WriteLine('```text')
    $Writer.WriteLine("IR3")
    $Writer.WriteLine("|")
    $Writer.WriteLine("+-- frontend/")
    $Writer.WriteLine("|   +-- React / TypeScript / Vite / Axios / OpenAPI")
    $Writer.WriteLine("|")
    $Writer.WriteLine("+-- ir3-backend/")
    $Writer.WriteLine("    +-- Spring Boot / Java / Controllers / Services / Repositories /reports")
    $Writer.WriteLine('```')
    $Writer.WriteLine("")

    # ESTRUCTURA REAL
    $Writer.WriteLine("# ESTRUCTURA REAL DEL PROYECTO")
    $Writer.WriteLine("")
    $Writer.WriteLine('```text')

    $Directories = Get-ProjectDirectories -CurrentPath $ProjectRoot | Sort-Object -Property FullName

    foreach ($Dir in $Directories) {
        $RelPath = Get-RelativePath -FullPath $Dir.FullName
        if ($RelPath -ne "") {
            $Writer.WriteLine("+-- $RelPath/")
        }
    }
    $Writer.WriteLine('```')
    $Writer.WriteLine("")

    # LISTA DE ARCHIVOS
    $Writer.WriteLine("# ARCHIVOS INCLUIDOS")
    $Writer.WriteLine("")
    foreach ($File in $Files) {
        $RelPath = Get-RelativePath -FullPath $File.FullName
        $Writer.WriteLine('- `' + $RelPath + '`')
    }
    $Writer.WriteLine("")

    # ESTADISTICAS Y LECTURA
    $TotalLines = 0
    $JavaFiles = 0; $TypeScriptFiles = 0; $ReactFiles = 0; $SqlFiles = 0; $CssFiles = 0; $ConfigFiles = 0; $jrxmlFiles = 0

    foreach ($File in $Files) {
        $Ext = if ($null -ne $File.Extension) {$File.Extension.ToLower() } else { "" }
        switch ($Ext) {
            ".java" { $JavaFiles++ }
            ".jrxml" { $jrxmlFiles++ }
            ".ts"   { $TypeScriptFiles++ }
            ".tsx"  { $ReactFiles++ }
            ".sql"  { $SqlFiles++ }
            ".css"  { $CssFiles++ }
            ".scss" { $CssFiles++ }
            ".json" { $ConfigFiles++ }
            ".xml"  { $ConfigFiles++ }
            ".yml"  { $ConfigFiles++ }
            ".yaml" { $ConfigFiles++ }
            ".properties" { $ConfigFiles++ }
        }

        try {
            $Content = Get-Content -Path $File.FullName -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
            if ($null -ne $Content -and$Content.Length -gt 0) {
                $TotalLines += ($Content -split "`r?`n").Count
            }
        } catch {}
    }

    $Writer.WriteLine("# ESTADISTICAS DEL PROYECTO")
    $Writer.WriteLine("")
    $Writer.WriteLine("| Concepto | Cantidad |")
    $Writer.WriteLine("|---|---:|")
    $Writer.WriteLine("| Archivos incluidos | $($Files.Count) |")
    $Writer.WriteLine("\vert{} Lineas aproximadas \vert{} $TotalLines |")
    $Writer.WriteLine("\vert{} Archivos Java \vert{} $JavaFiles |")
    $Writer.WriteLine("\vert{} TypeScript \vert{} $TypeScriptFiles |")
    $Writer.WriteLine("\vert{} React TSX \vert{} $ReactFiles |")
    $Writer.WriteLine("\vert{} SQL \vert{} $SqlFiles |")
    $Writer.WriteLine("\vert{} CSS / SCSS \vert{} $CssFiles |")
    $Writer.WriteLine("\vert{} Configuracion \vert{} $ConfigFiles |")
    $Writer.WriteLine("")

    # CODIGO FUENTE COMPLETO
    $Writer.WriteLine("# CODIGO FUENTE COMPLETO")
    $Writer.WriteLine("")

    $Counter = 0
    foreach ($File in $Files) {$Counter++
        $RelPath = Get-RelativePath -FullPath $File.FullName
        Write-Host "[$Counter/$($Files.Count)]$RelPath"

        $Lang = Get-Language -File$File
        $Category = Get-Category -RelativePath$RelPath

        $Writer.WriteLine("")
        $Writer.WriteLine("============================================================")
        $Writer.WriteLine("ARCHIVO: $RelPath")
        $Writer.WriteLine("CATEGORIA: $Category")
        $Writer.WriteLine("============================================================")
        $Writer.WriteLine("")

        try {
            $Content = Get-Content -Path $File.FullName -Raw -Encoding UTF8 -ErrorAction Stop
            if ($null -eq $Content) {$Content = "" }

            $Writer.WriteLine('```' + $Lang)
            $Writer.WriteLine($Content)
            $Writer.WriteLine('```')
        } catch {
            $Writer.WriteLine('```text')
            $Writer.WriteLine("[ERROR: No se pudo leer este archivo]")
            $Writer.WriteLine('```')
        }
    }

    # INSTRUCCIONES
    $Writer.WriteLine("")
    $Writer.WriteLine("---")
    $Writer.WriteLine("")
    $Writer.WriteLine("# INSTRUCCIONES PARA ANALIZAR ESTE PROYECTO")
    $Writer.WriteLine("")
    $Writer.WriteLine("Cuando se solicite modificar una funcionalidad:")
    $Writer.WriteLine("1. Identificar primero los archivos relacionados.")
    $Writer.WriteLine("2. Revisar Frontend y Backend si la funcionalidad utiliza API.")
    $Writer.WriteLine("3. Revisar DTOs y modelos.")
    $Writer.WriteLine("4. Revisar Controller, Service y Repository.")
    $Writer.WriteLine("5. Revisar los endpoints existentes antes de crear uno nuevo.")
    $Writer.WriteLine("6. Mantener compatibilidad entre Frontend y Backend.")
    $Writer.WriteLine("7. No modificar archivos generados automaticamente sin verificar su origen.")
    $Writer.WriteLine("8. No inventar tablas, columnas, endpoints o clases que no existan.")
    $Writer.WriteLine("9. Mostrar los archivos que deben modificarse.")
    $Writer.WriteLine("10. Mantener la arquitectura y convenciones existentes.")
    $Writer.WriteLine("")
    $Writer.WriteLine("# FIN DEL CONTEXTO")

} finally {
    $Writer.Close()
    $Writer.Dispose()
}

$OutputInfo = Get-Item -Path $OutputFile
$SizeMB = [Math]::Round($OutputInfo.Length / 1MB, 2)

Write-Host ""
Write-Host "============================================================"
Write-Host "             EXPORTACION TERMINADA EXITOSAMENTE"
Write-Host "============================================================"
Write-Host "Archivo generado: $OutputFile ($SizeMB MB)"