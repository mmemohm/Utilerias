# ============================================================
# EXPORTADOR DE CONTEXTO PARA IA - PROYECTO IR3 (BACK / FRONT)
# ============================================================

$ProjectRoot        = "C:\workspace\IR3"
$BackendOutputFile  = "C:\workspace\System_BACK_IR3.md"
$FrontendOutputFile = "C:\workspace\System_FRONT_IR3.md"

# Si es $true, incluye archivos globales (ej. .github/workflows/*.yml, README raiz)
# tanto en el archivo de Backend como en el de Frontend.
$IncludeGlobalInBoth = $true

# Normalizar ruta raiz
if (Test-Path -LiteralPath $ProjectRoot) {
    $ProjectRoot = (Get-Item -LiteralPath $ProjectRoot).FullName.TrimEnd("\", "/")
}

# ============================================================
# EXTENSIONES Y ARCHIVOS INCLUIDOS / EXCLUIDOS
# ============================================================

$IncludeExtensions = @(
    ".ts", ".tsx", ".js", ".jsx", ".css", ".scss", ".sass", ".less", ".html",
    ".java", ".properties", ".yml", ".yaml", ".sql", ".json", ".xml",
    ".gradle", ".kts", ".md", ".jrxml"
)

$IncludeFileNames = @(
    "package.json", "pom.xml", "build.gradle", "build.gradle.kts",
    "settings.gradle", "settings.gradle.kts", "Dockerfile", "docker-compose.yml",
    "docker-compose.yaml", "application.properties", "application.yml", "application.yaml",
    "openapi-config.json", "openapitools.json", "vite.config.ts", "vite.config.js",
    "tsconfig.json", "tsconfig.app.json", "tsconfig.node.json", "README.md",
    "main_ir3.yml", "main_ir3system.yml"
)

$ExcludeDirectories = @(
    "node_modules", "dist", "build", "target", ".git", ".idea", ".vs",
    ".gradle", "coverage", "out", "bin", "obj", ".settings", ".classpath",
    ".next", ".cache", "vendor", "tmp", "temp", "test", "node", "docs", "static","BD"
)

$ExcludeFiles = @(
    "package-lock.json",
    ".env", ".env.*",
    "*.pem", "*.key", "*.p12", "*.pfx", "*.jks", "*.keystore",
    "*.jar", "*.war", "*.class", "*.log", "*.tmp", "*.temp",
    "*.exe", "*.dll", "*.DS_Store"
)

# ============================================================
# FUNCIONES AUXILIARES
# ============================================================

function Get-RelativePath {
    param (
        [string]$FullPath
    )

    if ([string]::IsNullOrWhiteSpace($FullPath)) {
        return ""
    }

    if ($FullPath.StartsWith($ProjectRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        $Rel = $FullPath.Substring($ProjectRoot.Length)
        return $Rel.TrimStart("\", "/")
    }

    return $FullPath
}

function Get-TargetScope {
    param (
        [string]$RelativePath
    )

    if ([string]::IsNullOrWhiteSpace($RelativePath)) {
        return "GLOBAL"
    }

    $Path = $RelativePath.Replace("\", "/")

    if ($Path -match "^frontend(/|$)") {
        return "FRONTEND"
    }

    if ($Path -match "^ir3-backend(/|$)") {
        return "BACKEND"
    }

    if ($Path -match "^BD(/|$)" -or $Path -match "\.sql$") {
        return "BACKEND"
    }

    return "GLOBAL"
}

function Get-ProjectFiles {
    param (
        [string]$CurrentPath
    )

    $Items = @(Get-ChildItem -LiteralPath $CurrentPath -ErrorAction SilentlyContinue)

    foreach ($Item in $Items) {
        if ($null -eq $Item) {
            continue
        }

        if ($Item.PSIsContainer) {
            if ($Item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
                continue
            }
            if ($ExcludeDirectories -contains $Item.Name) {
                continue
            }

            Get-ProjectFiles -CurrentPath $Item.FullName
        }
        else {
            $IsExcluded = $false
            foreach ($Pattern in $ExcludeFiles) {
                if ($Item.Name -like $Pattern) {
                    $IsExcluded = $true
                    break
                }
            }
            if ($IsExcluded) {
                continue
            }

            $Ext = if ($null -ne $Item.Extension) { $Item.Extension.ToLower() } else { "" }
            if (($IncludeExtensions -contains $Ext) -or ($IncludeFileNames -contains $Item.Name)) {
                $Item
            }
        }
    }
}

function Get-ProjectDirectories {
    param (
        [string]$CurrentPath
    )

    $Items = @(Get-ChildItem -LiteralPath $CurrentPath -Directory -ErrorAction SilentlyContinue)

    foreach ($Item in $Items) {
        if ($null -eq $Item) {
            continue
        }
        if ($Item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
            continue
        }
        if ($ExcludeDirectories -contains $Item.Name) {
            continue
        }

        $Item
        Get-ProjectDirectories -CurrentPath $Item.FullName
    }
}

function Get-Language {
    param (
        $File
    )

    if ($null -eq $File -or $null -eq $File.Extension) {
        return "text"
    }

    $Ext = $File.Extension.ToString().ToLower()

    switch ($Ext) {
        ".java"       { return "java" }
        ".ts"         { return "typescript" }
        ".tsx"        { return "tsx" }
        ".js"         { return "javascript" }
        ".jsx"        { return "jsx" }
        ".css"        { return "css" }
        ".scss"       { return "scss" }
        ".sass"       { return "sass" }
        ".less"       { return "less" }
        ".html"       { return "html" }
        ".json"       { return "json" }
        ".xml"        { return "xml" }
        ".jrxml"      { return "xml" }
        ".sql"        { return "sql" }
        ".yml"        { return "yaml" }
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

    if ([string]::IsNullOrWhiteSpace($RelativePath)) {
        return "Other"
    }

    $Path = $RelativePath.Replace("\", "/")

    if ($Path -match "^frontend/") {
        if ($Path -match "/components?/") { return "Frontend / Components" }
        if ($Path -match "/pages?/")      { return "Frontend / Pages" }
        if ($Path -match "/services?/")   { return "Frontend / Services" }
        if ($Path -match "/hooks?/")      { return "Frontend / Hooks" }
        if ($Path -match "/types?/")      { return "Frontend / Types" }
        if ($Path -match "/constants?/")  { return "Frontend / Constants" }
        if ($Path -match "/api/")         { return "Frontend / API" }
        if ($Path -match "/utils?/")      { return "Frontend / Utils" }
        if ($Path -match "/openapi/")     { return "Frontend / OpenAPI" }
        if ($Path -match "/public/")      { return "Frontend / Public" }
        if ($Path -match "/scripts?/")    { return "Frontend / Scripts" }
        if ($Path -match "/assets?/")     { return "Frontend / Assets" }
        return "Frontend"
    }

    if ($Path -match "^ir3-backend/") {
        if ($Path -match "/controllers?/")              { return "Backend / Controllers" }
        if ($Path -match "/services?/")                 { return "Backend / Services" }
        if ($Path -match "/(repository|repositories)/") { return "Backend / Repositories" }
        if ($Path -match "/dto/")                       { return "Backend / DTOs" }
        if ($Path -match "/(entity|entities)/")         { return "Backend / Entities" }
        if ($Path -match "/(model|models)/")            { return "Backend / Models" }
        if ($Path -match "/config/")                    { return "Backend / Configuration" }
        if ($Path -match "/(exception|exceptions)/")    { return "Backend / Exceptions" }
        if ($Path -match "/security/")                  { return "Backend / Security" }
        if ($Path -match "/(mapper|mappers)/")          { return "Backend / Mappers" }
        if ($Path -match "/reports?/")                  { return "Backend / Reports" }
        if ($Path -match "/resources/")                 { return "Backend / Resources" }
        return "Backend"
    }

    if ($Path -match "^BD/" -or $Path -match "\.sql$") {
        return "Database / SQL"
    }

    if ($Path -match "(^|/)workflows/") {
        return "Global / Workflows"
    }

    if ($Path -match "package\.json|pom\.xml|vite\.config|tsconfig|openapi|application\.(properties|yml|yaml)") {
        return "Configuration"
    }

    return "Other"
}

function Write-ContextFile {
    param (
        [string]$OutputPath,
        [string]$SectionTitle,
        [string]$ScopeDescription,
        [array]$TargetFiles,
        [array]$TargetDirectories
    )

    $TargetFiles       = @($TargetFiles)
    $TargetDirectories = @($TargetDirectories)

    $OutputDir = Split-Path -Path $OutputPath -Parent
    if (-not [string]::IsNullOrWhiteSpace($OutputDir) -and -not (Test-Path -LiteralPath $OutputDir)) {
        New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
    }

    if (Test-Path -LiteralPath $OutputPath) {
        Remove-Item -LiteralPath $OutputPath -Force
    }

    $Utf8Encoding = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList $false
    $Writer       = $null
    $TotalLines   = 0

    try {
        $Writer = New-Object -TypeName System.IO.StreamWriter -ArgumentList $OutputPath, $false, $Utf8Encoding

        # ENCABEZADO
        $Writer.WriteLine("# CONTEXTO DEL PROYECTO IR3 - " + $SectionTitle)
        $Writer.WriteLine("")
        $Writer.WriteLine("Archivo generado automaticamente para utilizar como contexto en una IA.")
        $Writer.WriteLine("")
        $Writer.WriteLine("## Informacion del proyecto")
        $Writer.WriteLine("Proyecto: IR3")
        $Writer.WriteLine("Alcance: " + $ScopeDescription)
        $Writer.WriteLine("Ruta: " + $ProjectRoot)
        $Writer.WriteLine("Fecha: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss"))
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
        $Writer.WriteLine("    +-- Spring Boot / Java / Controllers / Services / Repositories / Reports")
        $Writer.WriteLine('```')
        $Writer.WriteLine("")

        # ESTRUCTURA REAL
        $Writer.WriteLine("# ESTRUCTURA REAL - " + $SectionTitle)
        $Writer.WriteLine("")
        $Writer.WriteLine('```text')
        foreach ($Dir in $TargetDirectories) {
            $RelPath = Get-RelativePath -FullPath $Dir.FullName
            if ($RelPath -ne "") {
                $Writer.WriteLine("+-- " + $RelPath + "/")
            }
        }
        $Writer.WriteLine('```')
        $Writer.WriteLine("")

        # LISTA DE ARCHIVOS
        $Writer.WriteLine("# ARCHIVOS INCLUIDOS")
        $Writer.WriteLine("")
        foreach ($File in $TargetFiles) {
            $RelPath = Get-RelativePath -FullPath $File.FullName
            $Writer.WriteLine('- `' + $RelPath + '`')
        }
        $Writer.WriteLine("")

        # ESTADISTICAS
        $JavaFiles       = 0
        $JrxmlFiles      = 0
        $TypeScriptFiles = 0
        $ReactFiles      = 0
        $SqlFiles        = 0
        $CssFiles        = 0
        $ConfigFiles     = 0

        foreach ($File in $TargetFiles) {
            $Ext = if ($null -ne $File.Extension) { $File.Extension.ToLower() } else { "" }
            switch ($Ext) {
                ".java"       { $JavaFiles++ }
                ".jrxml"      { $JrxmlFiles++ }
                ".ts"         { $TypeScriptFiles++ }
                ".tsx"        { $ReactFiles++ }
                ".sql"        { $SqlFiles++ }
                ".css"        { $CssFiles++ }
                ".scss"       { $CssFiles++ }
                ".json"       { $ConfigFiles++ }
                ".xml"        { $ConfigFiles++ }
                ".yml"        { $ConfigFiles++ }
                ".yaml"       { $ConfigFiles++ }
                ".properties" { $ConfigFiles++ }
            }

            try {
                $Content = Get-Content -LiteralPath $File.FullName -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
                if (-not [string]::IsNullOrEmpty($Content)) {
                    $TotalLines += ($Content -split "`r?`n").Count
                }
            }
            catch {
            }
        }

        $Writer.WriteLine("# ESTADISTICAS - " + $SectionTitle)
        $Writer.WriteLine("")
        $Writer.WriteLine("| Concepto | Cantidad |")
        $Writer.WriteLine("|---|---:|")
        $Writer.WriteLine("| Archivos incluidos | " + $TargetFiles.Count + " |")
        $Writer.WriteLine("| Lineas aproximadas | " + $TotalLines + " |")
        $Writer.WriteLine("| Archivos Java | " + $JavaFiles + " |")
        $Writer.WriteLine("| JasperReports JRXML | " + $JrxmlFiles + " |")
        $Writer.WriteLine("| TypeScript (.ts) | " + $TypeScriptFiles + " |")
        $Writer.WriteLine("| React TSX (.tsx) | " + $ReactFiles + " |")
        $Writer.WriteLine("| SQL | " + $SqlFiles + " |")
        $Writer.WriteLine("| CSS / SCSS | " + $CssFiles + " |")
        $Writer.WriteLine("| Configuracion | " + $ConfigFiles + " |")
        $Writer.WriteLine("")

        # CODIGO FUENTE COMPLETO
        $Writer.WriteLine("# CODIGO FUENTE COMPLETO")
        $Writer.WriteLine("")

        $Counter = 0
        foreach ($File in $TargetFiles) {
            $Counter++
            $RelPath = Get-RelativePath -FullPath $File.FullName
            Write-Host ("[" + $SectionTitle + "] [" + $Counter + "/" + $TargetFiles.Count + "] " + $RelPath)

            $Lang     = Get-Language -File $File
            $Category = Get-Category -RelativePath $RelPath

            $Writer.WriteLine("")
            $Writer.WriteLine("============================================================")
            $Writer.WriteLine("ARCHIVO: " + $RelPath)
            $Writer.WriteLine("CATEGORIA: " + $Category)
            $Writer.WriteLine("============================================================")
            $Writer.WriteLine("")

            try {
                $Content = Get-Content -LiteralPath $File.FullName -Raw -Encoding UTF8 -ErrorAction Stop
                if ($null -eq $Content) {
                    $Content = ""
                }

                $Writer.WriteLine('```' + $Lang)
                $Writer.WriteLine($Content)
                $Writer.WriteLine('```')
            }
            catch {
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
    }
    finally {
        if ($null -ne $Writer) {
            $Writer.Close()
            $Writer.Dispose()
        }
    }

    $OutputInfo = Get-Item -LiteralPath $OutputPath
    $SizeMB     = [Math]::Round($OutputInfo.Length / 1MB, 2)

    return [PSCustomObject]@{
        Title  = $SectionTitle
        Path   = $OutputPath
        Files  = $TargetFiles.Count
        Lines  = $TotalLines
        SizeMB = $SizeMB
    }
}

# ============================================================
# EJECUCION PRINCIPAL
# ============================================================

Clear-Host
Write-Host "============================================================"
Write-Host "   EXPORTADOR DE CONTEXTO IA - IR3 (BACK Y FRONT SEPARADOS)"
Write-Host "============================================================"
Write-Host ""

if (-not (Test-Path -LiteralPath $ProjectRoot)) {
    Write-Host ("ERROR: No existe la ruta del proyecto: " + $ProjectRoot) -ForegroundColor Red
    exit 1
}

Write-Host "Buscando archivos y directorios validos..."

$AllFiles       = @(Get-ProjectFiles -CurrentPath $ProjectRoot | Sort-Object -Property FullName)
$AllDirectories = @(Get-ProjectDirectories -CurrentPath $ProjectRoot | Sort-Object -Property FullName)

$BackendFiles = @($AllFiles | Where-Object {
    $Scope = Get-TargetScope -RelativePath (Get-RelativePath -FullPath $_.FullName)
    ($Scope -eq "BACKEND") -or ($IncludeGlobalInBoth -and $Scope -eq "GLOBAL")
})

$FrontendFiles = @($AllFiles | Where-Object {
    $Scope = Get-TargetScope -RelativePath (Get-RelativePath -FullPath $_.FullName)
    ($Scope -eq "FRONTEND") -or ($IncludeGlobalInBoth -and $Scope -eq "GLOBAL")
})

$BackendDirs = @($AllDirectories | Where-Object {
    $Scope = Get-TargetScope -RelativePath (Get-RelativePath -FullPath $_.FullName)
    ($Scope -eq "BACKEND") -or ($IncludeGlobalInBoth -and $Scope -eq "GLOBAL")
})

$FrontendDirs = @($AllDirectories | Where-Object {
    $Scope = Get-TargetScope -RelativePath (Get-RelativePath -FullPath $_.FullName)
    ($Scope -eq "FRONTEND") -or ($IncludeGlobalInBoth -and $Scope -eq "GLOBAL")
})

Write-Host ("Total encontrados  : " + $AllFiles.Count)
Write-Host ("Archivos BACKEND   : " + $BackendFiles.Count)
Write-Host ("Archivos FRONTEND  : " + $FrontendFiles.Count)
Write-Host ""

$BackResult = Write-ContextFile `
    -OutputPath $BackendOutputFile `
    -SectionTitle "BACKEND" `
    -ScopeDescription "Backend (ir3-backend), base de datos (BD / SQL) y configuracion global" `
    -TargetFiles $BackendFiles `
    -TargetDirectories $BackendDirs

Write-Host ""

$FrontResult = Write-ContextFile `
    -OutputPath $FrontendOutputFile `
    -SectionTitle "FRONTEND" `
    -ScopeDescription "Frontend (frontend) y configuracion global" `
    -TargetFiles $FrontendFiles `
    -TargetDirectories $FrontendDirs

Write-Host ""
Write-Host "============================================================"
Write-Host "             EXPORTACION TERMINADA EXITOSAMENTE"
Write-Host "============================================================"
Write-Host ("BACKEND  : " + $BackResult.Path + " | " + $BackResult.Files + " archivos | " + $BackResult.Lines + " lineas | " + $BackResult.SizeMB + " MB")
Write-Host ("FRONTEND : " + $FrontResult.Path + " | " + $FrontResult.Files + " archivos | " + $FrontResult.Lines + " lineas | " + $FrontResult.SizeMB + " MB")
