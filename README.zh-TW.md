# TrayBattery 藍牙電量

[English](README.md) · **繁體中文**

直接在 Windows 右下角查看藍牙電量。多台裝置時，圖示顯示最低電量，點一下即可查看完整清單。程式在本機執行，不開啟 PowerShell 視窗，也不佔用工作列按鈕。

[下載 Windows x64 安裝檔](https://github.com/jim51/TrayBattery/releases/latest/download/TrayBattery-Setup-x64.exe) · [版本紀錄與檔案校驗碼](https://github.com/jim51/TrayBattery/releases/latest)

## 安裝

1. 使用 Windows 10 或 11 x64，需有 Windows 的 PnpDevice 模組。請將 [PowerShell 7 x64](https://learn.microsoft.com/zh-tw/powershell/scripting/install/install-powershell-on-windows) 安裝於標準 Program Files 位置。系統原則須允許執行本機 PowerShell 指令碼。
2. 下載並執行 **TrayBattery-Setup-x64.exe**，只安裝給目前使用者。安裝檔未經程式碼簽章，Windows 可能提示發行者不明。執行前請先比對發行頁提供的 SHA-256 校驗碼。
3. 保留 **Start TrayBattery when I sign in** 勾選，登入後就會自動啟動。最後一頁勾選 **Launch TrayBattery**。若圖示藏在右下角的「∧」裡，可拖曳到時鐘旁。

## 圖示與操作

| 顯示 | 意義 |
| --- | --- |
| 綠色百分比 | 最低電量高於 20% |
| 橘色百分比 | 至少一台裝置剩下 20% 或更少 |
| 灰色短線 | 正在讀取、沒有有效電量或查詢失敗 |

滑鼠移到圖示上可看摘要。點一下可看完整清單與查詢時間。拖曳標題可移動浮窗，按 **−** 收回系統匣，按 **×** 或從右鍵選單選「結束」可退出。若有設定自動啟動，下次登入會再次執行。

每次查詢結束後等待 10 秒。程式依 Windows 裝置容器合併藍牙節點，採用每組第一筆 0 到 100 的有效電量，略過沒有讀數的裝置。Windows 可能保留斷線前的讀數，因此電量無法證明目前仍連線。程式不會將裝置名稱或讀數傳送到伺服器。

## 更新與移除

先從系統匣結束程式。更新時直接執行新版安裝檔，移除時請到 Windows「設定 → 應用程式」找 TrayBattery。安裝位置在目前使用者的 LocalAppData 下的 Programs 資料夾。安裝介面為英文，主程式在中文 Windows 介面顯示繁體中文，其他語系顯示英文。

## 自行建置與測試

請安裝 [Inno Setup 6](https://jrsoftware.org/isinfo.php) 和 .NET Framework 4.x C# 編譯器。以下指令可在專案根目錄的 PowerShell 7 各自執行。若 Inno Setup 位於其他目錄，可用 -Compiler 參數指定 ISCC.exe 完整路徑。

~~~powershell
pwsh -NoProfile -File ./Build.ps1
~~~

安裝檔與 SHA256SUMS.txt 會輸出到 dist/。以下測試涵蓋圖示、隱藏、還原和實際掃描，輸出可能含個人裝置名稱，分享前請遮蔽。

~~~powershell
pwsh -NoProfile -STA -File ./Battery.ps1 -Check
~~~
