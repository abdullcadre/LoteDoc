# Gives the packaged program the LoteDoc icon and name, then makes the files for GitHub: a ZIP and a single LoteDoc.exe.
# B4J's packager puts them only on build\LoteDoc.exe, which starts build\bin\LoteDoc.exe and ends.
# The second file stays open and is a copy of javaw.exe, so Windows showed the Java icon and "OpenJDK Platform binary".
# B4J runs this by itself after Project > Build Standalone Package (see #CustomBuildAction in LoteDoc.b4j).
$ErrorActionPreference = 'Stop'
try {
    $exe = Join-Path $PSScriptRoot 'Objects\temp\build\bin\LoteDoc.exe'
    $ico = Join-Path $PSScriptRoot '..\..\Assets\Icons\windows\lotedoc.ico'
    $theme = Get-Content -Raw (Join-Path $PSScriptRoot '..\Theme.bas')
    if ($theme -notmatch 'APP_VERSION As String = "([\d.]+)"') { throw 'APP_VERSION not found in Theme.bas' }
    $version = $Matches[1]
    $exe = (Resolve-Path $exe).Path
    $ico = (Resolve-Path $ico).Path

    Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

public static class ExeBrand {
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern IntPtr BeginUpdateResource(string file, bool deleteExisting);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool UpdateResource(IntPtr h, IntPtr type, IntPtr name, ushort lang, byte[] data, uint size);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool EndUpdateResource(IntPtr h, bool discard);

    const ushort LANG = 1033;

    static void Put(IntPtr h, int type, int id, byte[] data) {
        if (!UpdateResource(h, (IntPtr)type, (IntPtr)id, LANG, data, data == null ? 0u : (uint)data.Length))
            throw new Win32Exception(Marshal.GetLastWin32Error());
    }

    // iconGroup: the group id javaw.exe already uses (2000)
    public static void Apply(string exe, string ico, int iconGroup, string name, string version, string company) {
        byte[] f = File.ReadAllBytes(ico);
        int n = BitConverter.ToUInt16(f, 4);
        IntPtr h = BeginUpdateResource(exe, false);
        if (h == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
        bool ok = false;
        try {
            MemoryStream g = new MemoryStream();
            BinaryWriter w = new BinaryWriter(g);
            w.Write((ushort)0); w.Write((ushort)1); w.Write((ushort)n);
            for (int i = 0; i < n; i++) {
                int e = 6 + i * 16;
                int size = BitConverter.ToInt32(f, e + 8), at = BitConverter.ToInt32(f, e + 12);
                byte[] img = new byte[size];
                Buffer.BlockCopy(f, at, img, 0, size);
                int id = 101 + i;
                Put(h, 3, id, img);
                w.Write(f, e, 12);
                w.Write((ushort)id);
            }
            w.Flush();
            Put(h, 14, iconGroup, g.ToArray());
            Put(h, 16, 1, VersionInfo(name, version, company, Path.GetFileName(exe)));
            ok = true;
        } finally {
            if (!EndUpdateResource(h, !ok) && ok) throw new Win32Exception(Marshal.GetLastWin32Error());
        }
    }

    // One version block: length, value length, type, key, value, children (each aligned to 4 bytes)
    static byte[] Block(string key, byte[] value, int valueLength, bool text, params byte[][] children) {
        MemoryStream m = new MemoryStream();
        BinaryWriter w = new BinaryWriter(m);
        w.Write((ushort)0); w.Write((ushort)valueLength); w.Write((ushort)(text ? 1 : 0));
        w.Write(Encoding.Unicode.GetBytes(key + "\0"));
        Pad(w, m);
        w.Write(value);
        foreach (byte[] c in children) { Pad(w, m); w.Write(c); }
        w.Flush();
        byte[] r = m.ToArray();
        r[0] = (byte)r.Length; r[1] = (byte)(r.Length >> 8);
        return r;
    }
    static void Pad(BinaryWriter w, MemoryStream m) { w.Flush(); while (m.Length % 4 != 0) { w.Write((byte)0); w.Flush(); } }
    static byte[] Str(string k, string v) { return Block(k, Encoding.Unicode.GetBytes(v + "\0"), v.Length + 1, true); }

    static byte[] VersionInfo(string name, string version, string company, string file) {
        string[] p = version.Split('.');
        uint[] v = new uint[4];
        for (int i = 0; i < p.Length && i < 4; i++) v[i] = uint.Parse(p[i]);
        uint ms = v[0] << 16 | v[1], ls = v[2] << 16 | v[3];
        MemoryStream m = new MemoryStream();
        BinaryWriter w = new BinaryWriter(m);
        foreach (uint x in new uint[] { 0xFEEF04BD, 0x10000, ms, ls, ms, ls, 0x3F, 0, 0x40004, 1, 0, 0, 0 }) w.Write(x);
        w.Flush();
        byte[] none = new byte[0];
        byte[] table = Block("040904B0", none, 0, true,
            Str("CompanyName", company), Str("FileDescription", name), Str("FileVersion", version),
            Str("InternalName", name), Str("OriginalFilename", file), Str("ProductName", name), Str("ProductVersion", version));
        byte[] tr = Block("Translation", new byte[] { 0x09, 0x04, 0xB0, 0x04 }, 4, false);
        return Block("VS_VERSION_INFO", m.ToArray(), 52, false,
            Block("StringFileInfo", none, 0, true, table), Block("VarFileInfo", none, 0, true, tr));
    }
}
'@

    Set-ItemProperty $exe -Name IsReadOnly -Value $false
    # javaw.exe is signed, and the changes below break that signature. What is left of it makes the Microsoft Store refuse the package
    $bytes = [IO.File]::ReadAllBytes($exe)
    $at = [BitConverter]::ToInt32($bytes, 0x3C) + 24
    if ([BitConverter]::ToUInt16($bytes, $at) -eq 0x20B) { $at += 144 } else { $at += 128 }
    $start = [BitConverter]::ToInt32($bytes, $at)
    $size = [BitConverter]::ToInt32($bytes, $at + 4)
    if ($start -gt 0) {
        [Array]::Clear($bytes, $at, 8)
        # The signature is at the end of the file
        if ($start + $size -eq $bytes.Length) { [Array]::Resize([ref]$bytes, $start) }
        [IO.File]::WriteAllBytes($exe, $bytes)
    }
    [ExeBrand]::Apply($exe, $ico, 2000, 'LoteDoc', $version, 'Abdul Cadre Hassamo')

    # Windows keeps old icons in a cache: ask it to read them again
    $refresh = Join-Path $env:WINDIR 'System32\ie4uinit.exe'
    if (Test-Path $refresh) { & $refresh -show }
    Write-Output "LoteDoc $version icon and name set in $exe"
} catch {
    Write-Output "LoteDoc icon NOT set: $_"
    exit 1
}

# ZIP for the GitHub release: everything in build except bin\Data, which holds the batches and templates of this computer
try {
    $build = (Resolve-Path (Join-Path $PSScriptRoot 'Objects\temp\build')).Path
    # A folder for each version: the file of the last one may still be open, or on its way to GitHub
    $release = Join-Path $PSScriptRoot "Objects\$version"
    [void](New-Item -ItemType Directory -Force $release)
    $zip = Join-Path $release "LoteDoc-$version-windows.zip"
    if (Test-Path $zip) { Remove-Item $zip }
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::Open($zip, 'Create')
    try {
        foreach ($file in Get-ChildItem $build -Recurse -File -Force) {
            $entry = $file.FullName.Substring($build.Length + 1).Replace('\', '/')
            if ($entry -like 'bin/Data/*') { continue }
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $entry, 'Optimal')
        }
    } finally { $archive.Dispose() }
    Write-Output "Ready to publish: $zip"
} catch {
    Write-Output "ZIP NOT made: $_"
    exit 1
}

# LoteDoc.exe, the program in a single file (see portable.cs). The C# compiler is part of Windows.
try {
    $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
    $out = Join-Path $release 'LoteDoc.exe'
    $code = Join-Path $PSScriptRoot 'Objects\portable.cs'
    if (Test-Path $out) { Remove-Item $out }
    $text = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'portable.cs')).Replace('"0.0.0"', '"' + $version + '"')
    [IO.File]::WriteAllText($code, $text, [Text.Encoding]::UTF8)
    & $csc /nologo /target:winexe /optimize "/out:$out" "/win32icon:$ico" "/resource:$zip,app.zip" /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.IO.Compression.dll $code
    if (-not (Test-Path $out)) { throw 'the compiler gave no file' }
    Remove-Item $code
    Write-Output "Ready to publish: $out"
} catch {
    Write-Output "LoteDoc.exe NOT made. If it is open, or being sent to GitHub, wait, close it and build again. $_"
    exit 1
}
