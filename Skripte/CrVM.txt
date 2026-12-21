function CreVMs {
    [int]$anzahl = Read-Host "Wieviele Computer sollen angelegt werden?"
    $baseDir = "C:\VM2"
    $isoPath = "$baseDir\WinServer25US.iso"
    $templatePath = "$baseDir\autounattend_template.xml"
    $defaultSwitch = "Privat1"

    # Passwort automatisch aus der gespeicherten Datei laden
    $cred = Import-Clixml -Path "$baseDir\admin_cred.xml"
    $adminPass = $cred.GetNetworkCredential().Password

    for ($i = 1; $i -le $anzahl; $i++) {
        # Namensgebung
        $pcName = Read-Host "Wie soll der Computer $i heißen?"

        # Erstellung (-NewVHDPath mit .vhdx und Doppelpunkt bei C:\)
        New-VM -Name $pcName `
               -Generation 2 `
               -MemoryStartupBytes 4GB `
               -NewVHDPath "$baseDir\$pcName\HDD\$pcName.vhdx" `
               -NewVHDSizeBytes 40GB `
               -Path "$baseDir\$pcName" `
               -SwitchName $defaultSwitch

        Set-VMProcessor -VMName $pcName -Count 4

        # TPM aktivieren (benötigt zwingend vorher Set-VMKeyProtector!)
        Set-VMKeyProtector -VMName $pcName -NewLocalKeyProtector
        Enable-VMTPM -VMName $pcName

        Add-VMNetworkAdapter -VMName $pcName -SwitchName "internet"

        Add-VMDvdDrive -VMName $pcName -Path $isoPath
        $dvd = Get-VMDvdDrive -VMName $pcName
        Set-VMFirmware -VMName $pcName -FirstBootDevice $dvd
    }
}
