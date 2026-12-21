using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Diagnostics;
using System.Windows.Forms;

internal static class Installer
{
    [STAThread]
    private static int Main()
    {
        var result = MessageBox.Show(
            "Pont Pont Shop ကို install လုပ်မလား?",
            "Pont Pont Shop Installer",
            MessageBoxButtons.YesNo,
            MessageBoxIcon.Question);

        if (result != DialogResult.Yes)
        {
            return 0;
        }

        try
        {
            string installDir = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "Pont Pont Shop");
            string tempDir = Path.Combine(
                Path.GetTempPath(),
                "PontPontShop-" + Guid.NewGuid().ToString("N"));
            string archivePath = Path.Combine(tempDir, "release.zip");

            Directory.CreateDirectory(tempDir);
            using (Stream resource = Assembly.GetExecutingAssembly().GetManifestResourceStream("release.zip"))
            {
                if (resource == null)
                {
                    throw new InvalidOperationException("Release archive resource ကို မတွေ့ပါ။");
                }

                using (FileStream output = File.Create(archivePath))
                {
                    resource.CopyTo(output);
                }
            }

            string extractDir = Path.Combine(tempDir, "extracted");
            ZipFile.ExtractToDirectory(archivePath, extractDir);

            if (Directory.Exists(installDir))
            {
                Directory.Delete(installDir, true);
            }

            string releaseDir = Path.Combine(extractDir, "Release");
            if (!Directory.Exists(releaseDir))
            {
                throw new DirectoryNotFoundException("Release folder ကို archive ထဲမှာ မတွေ့ပါ။");
            }

            Directory.CreateDirectory(installDir);
            CopyDirectory(releaseDir, installDir);

            string exePath = Path.Combine(installDir, "pont_pont_shop.exe");
            string startMenuDir = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
                @"Microsoft\Windows\Start Menu\Programs");
            Directory.CreateDirectory(startMenuDir);
            string desktopDir = Environment.GetFolderPath(
                Environment.SpecialFolder.DesktopDirectory);
            string startMenuShortcut = Path.Combine(startMenuDir, "Pont Pont Shop.lnk");
            string desktopShortcut = Path.Combine(desktopDir, "Pont Pont Shop.lnk");

            string psScript =
                "$shell=New-Object -ComObject WScript.Shell;" +
                "$targets=@('" + startMenuShortcut.Replace("'", "''") + "','" +
                desktopShortcut.Replace("'", "''") + "');" +
                "foreach($target in $targets){$s=$shell.CreateShortcut($target);" +
                "$s.TargetPath='" + exePath.Replace("'", "''") + "';" +
                "$s.WorkingDirectory='" + installDir.Replace("'", "''") + "';" +
                "$s.IconLocation='" + exePath.Replace("'", "''") + ",0';" +
                "$s.Description='Pont Pont Shop';" +
                "$s.Save()}";
            string encodedScript = Convert.ToBase64String(
                System.Text.Encoding.Unicode.GetBytes(psScript));
            Process shortcutProcess = Process.Start(new ProcessStartInfo
            {
                FileName = "powershell.exe",
                Arguments = "-NoProfile -ExecutionPolicy Bypass -EncodedCommand " + encodedScript,
                WindowStyle = ProcessWindowStyle.Hidden,
                UseShellExecute = false
            });
            shortcutProcess.WaitForExit();

            TryDeleteDirectory(tempDir);

            if (MessageBox.Show(
                    "Install ပြီးပါပြီ။ Pont Pont Shop ကို ဖွင့်မလား?",
                    "Pont Pont Shop Installer",
                    MessageBoxButtons.YesNo,
                    MessageBoxIcon.Information) == DialogResult.Yes)
            {
                Process.Start(exePath);
            }

            return 0;
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                "Install မအောင်မြင်ပါ:\n" + ex.Message,
                "Pont Pont Shop Installer",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error);
            return 1;
        }
    }

    private static void CopyDirectory(string source, string destination)
    {
        foreach (string directory in Directory.GetDirectories(source, "*", SearchOption.AllDirectories))
        {
            Directory.CreateDirectory(directory.Replace(source, destination));
        }

        foreach (string file in Directory.GetFiles(source, "*", SearchOption.AllDirectories))
        {
            File.Copy(file, file.Replace(source, destination), true);
        }
    }

    private static void TryDeleteDirectory(string path)
    {
        if (!Directory.Exists(path))
        {
            return;
        }

        try
        {
            foreach (string file in Directory.GetFiles(path, "*", SearchOption.AllDirectories))
            {
                File.SetAttributes(file, FileAttributes.Normal);
            }

            Directory.Delete(path, true);
        }
        catch
        {
            // Temporary cleanup should not turn a successful install into a failure.
        }
    }
}
