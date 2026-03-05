<# :
@echo off
chcp 65001 > nul
title E-Batch
setlocal

set "BASEDIR=%~dp0"
set "ACTIONDIR=%BASEDIR%E-Batch\action"

if not exist "%ACTIONDIR%" (
    mkdir "%ACTIONDIR%"
)

set "PS_TARGET_DIR=%ACTIONDIR%"

cls

:: Définition des couleurs (ANSI)
set "blue=[94m"
set "white=[97m"
set "gray=[90m"
set "reset=[0m"

echo.
echo   VERSION 2.0.4
echo.
echo.
echo.
echo    		%blue%███████╗         %white%██████╗  █████╗ ████████╗ ██████╗██╗  ██╗
echo   	 	%blue%██╔════╝         %white%██╔══██╗██╔══██╗╚══██╔══╝██╔════╝██║  ██║
echo    		%blue%█████╗   %gray%█████╗  %white%██████╔╝███████║   ██║   ██║     ███████║
echo    		%blue%██╔══╝   %gray%╚════╝  %white%██╔══██╗██╔══██║   ██║   ██║     ██╔══██║
echo    		%blue%███████╗         %white%██████╔╝██║  ██║   ██║   ╚██████╗██║  ██║
echo    		%blue%╚══════╝         %white%╚═════╝ ╚═╝  ╚═╝   ╚═╝    ╚═════╝╚═╝  ╚═╝
echo.
echo.
echo.
echo.
echo.
echo.
echo   Par CAPOAPK
echo   Copyright 2026 © "E-Batch"
echo   Tous droits reserves et toute reproduction est strictement interdite.
echo.
pause

powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression ([System.IO.File]::ReadAllText('%~f0'))"
cls
if %errorlevel% NEQ 0 (
    echo.
    echo [ERREUR] Le script a rencontré un problème.
    pause
)
cls
endlocal
exit /b
: #>
# --- DÉBUT DU CODE POWERSHELL ---

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# --- Configuration ---
$ActionDir = $env:PS_TARGET_DIR
$CurrentFile = $null
$IsDirty = $false
$LastSearchText = ""
$LastSearchIndex = 0

# --- Forme Principale ---
$form = New-Object System.Windows.Forms.Form
$form.Text = "E-Batch"
$form.Size = New-Object System.Drawing.Size(1000, 750)
$form.StartPosition = "CenterScreen"
$form.KeyPreview = $true
$form.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($PSHOME + "\powershell.exe")

# --- Menu Principal (MenuStrip) ---
$menuStrip = New-Object System.Windows.Forms.MenuStrip
$menuStrip.BackColor = [System.Drawing.Color]::FromArgb(45, 45, 48)
$menuStrip.ForeColor = [System.Drawing.Color]::White

# Fonction pour créer un menu
function Create-MenuItem($text, $shortcutKeys, $clickEvent) {
    $item = New-Object System.Windows.Forms.ToolStripMenuItem
    $item.Text = $text
    if ($shortcutKeys) { $item.ShortcutKeys = $shortcutKeys }
    if ($clickEvent) { $item.Add_Click($clickEvent) }
    return $item
}

# 1. Menu Fichier
$menuFile = New-Object System.Windows.Forms.ToolStripMenuItem("Fichier")
[void]$menuFile.DropDownItems.Add((Create-MenuItem "Nouveau" "Control, N" { New-File }))
[void]$menuFile.DropDownItems.Add((Create-MenuItem "Ouvrir..." "Control, O" { Open-File }))
[void]$menuFile.DropDownItems.Add((Create-MenuItem "Enregistrer" "Control, S" { Save-File }))
[void]$menuFile.DropDownItems.Add((New-Object System.Windows.Forms.ToolStripSeparator))
[void]$menuFile.DropDownItems.Add((Create-MenuItem "Quitter" "Alt, F4" { $form.Close() }))

# 2. Menu Edition (Recherche)
$menuEdit = New-Object System.Windows.Forms.ToolStripMenuItem("Edition")
[void]$menuEdit.DropDownItems.Add((Create-MenuItem "Rechercher..." "Control, F" { Show-SearchBox }))

# 3. Menu Apparence (Couleurs)
$menuView = New-Object System.Windows.Forms.ToolStripMenuItem("Apparence")
[void]$menuView.DropDownItems.Add((Create-MenuItem "Changer couleur du Fond..." $null { Change-Color "Back" }))
[void]$menuView.DropDownItems.Add((Create-MenuItem "Changer couleur du Texte..." $null { Change-Color "Fore" }))
[void]$menuView.DropDownItems.Add((Create-MenuItem "Réinitialiser les couleurs" $null { Reset-Colors }))

# 4. Menu Exécuter
$menuRun = New-Object System.Windows.Forms.ToolStripMenuItem("Exécuter")
$menuRunItem = Create-MenuItem "Lancer le script" "F5" { Run-Current-Script }
$menuRunItem.ForeColor = [System.Drawing.Color]::LightGreen # Juste pour le style
[void]$menuRun.DropDownItems.Add($menuRunItem)

$menuStrip.Items.AddRange(@($menuFile, $menuEdit, $menuView, $menuRun))

# --- Zone de texte ---
$textBox = New-Object System.Windows.Forms.TextBox
$textBox.Multiline = $true
$textBox.ScrollBars = "Both"
$textBox.Dock = "Fill"
$textBox.Font = New-Object System.Drawing.Font("Consolas", 11)
$textBox.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
$textBox.ForeColor = [System.Drawing.Color]::FromArgb(220, 220, 220)
$textBox.AcceptsTab = $true
$textBox.BorderStyle = "None"
$textBox.HideSelection = $false

# --- Barre de statut ---
$statusStrip = New-Object System.Windows.Forms.StatusStrip
$statusStrip.BackColor = [System.Drawing.Color]::FromArgb(0, 122, 204)
$statusStrip.ForeColor = [System.Drawing.Color]::White

$statusLabel = New-Object System.Windows.Forms.ToolStripStatusLabel
$statusLabel.Text = "Prêt"
$statusLabel.Spring = $true
$statusLabel.TextAlign = "MiddleLeft"
[void]$statusStrip.Items.Add($statusLabel)

# --- Logique : Couleurs ---
function Change-Color($target) {
    $cd = New-Object System.Windows.Forms.ColorDialog
    $cd.FullOpen = $true
    if ($target -eq "Back") { $cd.Color = $textBox.BackColor }
    else { $cd.Color = $textBox.ForeColor }

    if ($cd.ShowDialog() -eq "OK") {
        if ($target -eq "Back") { $textBox.BackColor = $cd.Color }
        else { $textBox.ForeColor = $cd.Color }
    }
}

function Reset-Colors {
    $textBox.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
    $textBox.ForeColor = [System.Drawing.Color]::FromArgb(220, 220, 220)
}

# --- Logique : Recherche ---
function Show-SearchBox {
    $sForm = New-Object System.Windows.Forms.Form
    $sForm.Text = "Rechercher"
    $sForm.Size = New-Object System.Drawing.Size(350, 120)
    $sForm.StartPosition = "CenterParent"
    $sForm.FormBorderStyle = "FixedToolWindow"

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = "Texte à trouver :"
    $lbl.Location = New-Object System.Drawing.Point(10, 15)
    $lbl.AutoSize = $true

    $txtSearch = New-Object System.Windows.Forms.TextBox
    $txtSearch.Location = New-Object System.Drawing.Point(110, 12)
    $txtSearch.Width = 200
    $txtSearch.Text = $script:LastSearchText

    $btnFind = New-Object System.Windows.Forms.Button
    $btnFind.Text = "Suivant"
    $btnFind.Location = New-Object System.Drawing.Point(235, 50)
    $sForm.AcceptButton = $btnFind

    $btnFind.Add_Click({
        $searchText = $txtSearch.Text
        if ([string]::IsNullOrEmpty($searchText)) { return }
        
        $script:LastSearchText = $searchText
        
        $text = $textBox.Text
        
        if ($script:LastSearchIndex -ge $text.Length) { $script:LastSearchIndex = 0 }
        
        $foundIndex = $text.IndexOf($searchText, $script:LastSearchIndex, [System.StringComparison]::CurrentCultureIgnoreCase)
        
        if ($foundIndex -eq -1) {
            $foundIndex = $text.IndexOf($searchText, 0, [System.StringComparison]::CurrentCultureIgnoreCase)
        }

        if ($foundIndex -ne -1) {
            $textBox.Select($foundIndex, $searchText.Length)
            $textBox.ScrollToCaret()
            $textBox.Focus()
            $script:LastSearchIndex = $foundIndex + 1
            $sForm.Close()
        } else {
            [System.Windows.Forms.MessageBox]::Show("Texte introuvable.")
            $script:LastSearchIndex = 0
        }
    })

    $sForm.Controls.AddRange(@($lbl, $txtSearch, $btnFind))
    [void]$sForm.ShowDialog()
}

# --- Logique : Fichiers ---
function Update-Title {
    $dirty = if ($IsDirty) { "*" } else { "" }
    $name = if ($CurrentFile) { [System.IO.Path]::GetFileName($CurrentFile) } else { "Sans Titre" }
    $form.Text = "$dirty$name - E-Batch"
}

function New-File {
    if ($IsDirty -and [System.Windows.Forms.MessageBox]::Show("Sauvegarder ?", "Confirm", "YesNo") -eq "Yes") { Save-File }
    $textBox.Text = ""
    $script:CurrentFile = $null; $script:IsDirty = $false; Update-Title
}

function Open-File {
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.InitialDirectory = $ActionDir
    $dlg.Filter = "Scripts (*.ps1;*.bat)|*.ps1;*.bat|Txt|*.txt|All|*.*"
    if ($dlg.ShowDialog() -eq "OK") {
        $textBox.Text = Get-Content $dlg.FileName -Raw -Encoding UTF8
        $script:CurrentFile = $dlg.FileName; $script:IsDirty = $false; Update-Title
    }
}

function Save-File {
    if (-not $CurrentFile) {
        $dlg = New-Object System.Windows.Forms.SaveFileDialog
        $dlg.InitialDirectory = $ActionDir
        $dlg.Filter = "PS1|*.ps1|BAT|*.bat|TXT|*.txt"
        if ($dlg.ShowDialog() -ne "OK") { return }
        $script:CurrentFile = $dlg.FileName
    }
    Set-Content -Path $CurrentFile -Value $textBox.Text -Encoding UTF8
    $script:IsDirty = $false; Update-Title
    $statusLabel.Text = "Enregistré avec succès."
}

function Run-Current-Script {
    $code = $textBox.Text
    if ([string]::IsNullOrWhiteSpace($code)) { return }
    $statusLabel.Text = "Exécution..."
    $form.Cursor = "WaitCursor"
    
    $temp = [System.IO.Path]::GetTempFileName() + ".ps1"
    $isBat = $code.Contains("@echo off") -or ($CurrentFile -match "\.(bat|cmd)$")
    
    try {
        if ($isBat) {
            $temp = $temp -replace ".ps1$", ".bat"
            Set-Content $temp $code -Encoding Default
            Start-Process cmd "/c `"$temp`" & pause"
        } else {
            Set-Content $temp $code -Encoding UTF8
            Start-Process powershell "-NoProfile -ExecutionPolicy Bypass -File `"$temp`""
        }
    } finally {
        $form.Cursor = "Default"
        $statusLabel.Text = "Prêt"
    }
}

$textBox.Add_TextChanged({ 
    if (-not $IsDirty) { $script:IsDirty = $true; Update-Title } 
})

# --- Assemblage ---
$form.MainMenuStrip = $menuStrip
$form.Controls.Add($textBox)
$form.Controls.Add($statusStrip)
$form.Controls.Add($menuStrip)

Update-Title
[void]$form.ShowDialog()