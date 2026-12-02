# Tobii Game Toggle: window for choosing which games turn the eye tracker on.
# Edits games.json in the install folder; the background watcher picks changes up within a few seconds.
param(
    [string]$DataDir = 'C:\ProgramData\TobiiSCToggle',
    [string]$RenderTo   # internal: save a PNG of the window and exit (used for README screenshots)
)

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

$GamesFile  = Join-Path $DataDir 'games.json'
$StatusFile = Join-Path $DataDir 'status.json'
$IconFile   = Join-Path $PSScriptRoot 'TobiiGameToggle.ico'

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Tobii Game Toggle" Width="560" Height="700" MinWidth="480" MinHeight="560"
        WindowStartupLocation="CenterScreen" Background="#0B1626" FontFamily="Segoe UI" FontSize="14"
        Foreground="#E6F1FF" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <SolidColorBrush x:Key="Card"   Color="#13243B"/>
    <SolidColorBrush x:Key="Line"   Color="#24405F"/>
    <SolidColorBrush x:Key="Muted"  Color="#8FB0CF"/>
    <SolidColorBrush x:Key="Accent" Color="#22B8E0"/>

    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="#E6F1FF"/>
      <Setter Property="Background" Value="#1B3352"/>
      <Setter Property="BorderBrush" Value="#2C4A6E"/>
      <Setter Property="Padding" Value="14,8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.7"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background" Value="#22B8E0"/>
      <Setter Property="BorderBrush" Value="#22B8E0"/>
      <Setter Property="Foreground" Value="#03101C"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
    <Style x:Key="Remove" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="BorderBrush" Value="Transparent"/>
      <Setter Property="Foreground" Value="#FF8A9B"/>
      <Setter Property="Padding" Value="10,4"/>
    </Style>

    <Style TargetType="TextBox">
      <Setter Property="Foreground" Value="#E6F1FF"/>
      <Setter Property="CaretBrush" Value="#E6F1FF"/>
      <Setter Property="Background" Value="#0B1626"/>
      <Setter Property="BorderBrush" Value="#2C4A6E"/>
      <Setter Property="Padding" Value="0"/>
      <Setter Property="Height" Value="36"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="8">
              <ScrollViewer x:Name="PART_ContentHost" Margin="8,0" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#22B8E0"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid Margin="24">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <!-- Header -->
    <DockPanel Grid.Row="0" Margin="0,0,0,18">
      <Viewbox Width="48" Height="48" DockPanel.Dock="Left" Margin="0,0,14,0">
        <Canvas Width="256" Height="256">
          <Rectangle Width="256" Height="256" RadiusX="56" RadiusY="56" Fill="#13243B"/>
          <Canvas Clip="M28,128 C70,104 186,104 228,128 C186,194 70,194 28,128 Z">
            <Ellipse Canvas.Left="88" Canvas.Top="94" Width="80" Height="80" Fill="#22B8E0"/>
            <Ellipse Canvas.Left="112" Canvas.Top="118" Width="32" Height="32" Fill="#050A14"/>
          </Canvas>
          <Path Data="M28,128 C70,104 186,104 228,128 C186,194 70,194 28,128 Z" Stroke="#7FF3FF" StrokeThickness="12"
                StrokeLineJoin="Round"/>
          <Path Data="M78,113 L70,96 M128,107 L128,88 M178,113 L186,96" Stroke="#7FF3FF" StrokeThickness="10"
                StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
        </Canvas>
      </Viewbox>
      <StackPanel VerticalAlignment="Center">
        <TextBlock Text="Tobii Game Toggle" FontSize="22" FontWeight="SemiBold"/>
        <TextBlock Text="Your eye tracker turns on only while one of these games is running."
                   Foreground="{StaticResource Muted}" TextWrapping="Wrap"/>
      </StackPanel>
    </DockPanel>

    <!-- Status -->
    <Border Grid.Row="1" Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1"
            CornerRadius="12" Padding="16,12" Margin="0,0,0,18">
      <DockPanel>
        <Ellipse x:Name="StatusDot" Width="12" Height="12" Fill="#6B8BAD" Margin="0,0,12,0" VerticalAlignment="Center"/>
        <StackPanel>
          <TextBlock x:Name="StatusTitle" Text="Checking&#x2026;" FontWeight="SemiBold"/>
          <TextBlock x:Name="StatusDetail" Foreground="{StaticResource Muted}" FontSize="13" TextWrapping="Wrap"/>
        </StackPanel>
      </DockPanel>
    </Border>

    <!-- Game list -->
    <Border Grid.Row="2" Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1"
            CornerRadius="12" Padding="6">
      <DockPanel>
        <TextBlock DockPanel.Dock="Top" Text="YOUR GAMES" Margin="12,8,0,6" FontSize="12" FontWeight="SemiBold"
                   Foreground="{StaticResource Muted}"/>
        <Grid>
          <TextBlock x:Name="EmptyText" Text="No games yet. Add one below." Foreground="{StaticResource Muted}"
                     HorizontalAlignment="Center" VerticalAlignment="Center"/>
          <ScrollViewer VerticalScrollBarVisibility="Auto">
            <ItemsControl x:Name="GameList">
              <ItemsControl.ItemTemplate>
                <DataTemplate>
                  <Border Padding="12,10" Margin="4,2" CornerRadius="8" Background="#0F1E33">
                    <DockPanel>
                      <Button DockPanel.Dock="Right" Content="Remove" Style="{DynamicResource Remove}" Tag="{Binding}"
                              VerticalAlignment="Center"/>
                      <StackPanel>
                        <TextBlock Text="{Binding name}" FontWeight="SemiBold"/>
                        <TextBlock Text="{Binding exe}" Foreground="{DynamicResource Muted}" FontSize="12"/>
                      </StackPanel>
                    </DockPanel>
                  </Border>
                </DataTemplate>
              </ItemsControl.ItemTemplate>
            </ItemsControl>
          </ScrollViewer>
        </Grid>
      </DockPanel>
    </Border>

    <!-- Add game -->
    <Border Grid.Row="3" Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1"
            CornerRadius="12" Padding="16" Margin="0,18,0,0">
      <StackPanel>
        <TextBlock Text="ADD A GAME" FontSize="12" FontWeight="SemiBold" Foreground="{StaticResource Muted}" Margin="0,0,0,10"/>
        <Grid Margin="0,0,0,10">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="10"/>
            <ColumnDefinition Width="*"/>
          </Grid.ColumnDefinitions>
          <Button x:Name="BrowseBtn" Grid.Column="0" Content="Browse for game .exe&#x2026;" Style="{StaticResource Btn}"/>
          <Button x:Name="RunningBtn" Grid.Column="2" Content="Pick a running app &#x25BE;" Style="{StaticResource Btn}">
            <Button.ContextMenu><ContextMenu x:Name="RunningMenu"/></Button.ContextMenu>
          </Button>
        </Grid>
        <Grid>
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="10"/>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="10"/>
            <ColumnDefinition Width="Auto"/>
          </Grid.ColumnDefinitions>
          <StackPanel Grid.Column="0">
            <TextBlock Text="Name" FontSize="12" Foreground="{StaticResource Muted}" Margin="2,0,0,4"/>
            <TextBox x:Name="NameBox"/>
          </StackPanel>
          <StackPanel Grid.Column="2">
            <TextBlock Text="Process (.exe)" FontSize="12" Foreground="{StaticResource Muted}" Margin="2,0,0,4"/>
            <TextBox x:Name="ProcBox"/>
          </StackPanel>
          <Button x:Name="AddBtn" Grid.Column="4" Content="Add game" Style="{StaticResource Primary}"
                  VerticalAlignment="Bottom" IsDefault="True"/>
        </Grid>
        <TextBlock x:Name="Message" Margin="2,10,0,0" FontSize="13" Foreground="#FF8A9B" TextWrapping="Wrap"
                   Visibility="Collapsed"/>
      </StackPanel>
    </Border>
  </Grid>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load([System.Xml.XmlNodeReader]::new($xaml))
$ui = @{}
foreach ($n in 'StatusDot','StatusTitle','StatusDetail','GameList','EmptyText','BrowseBtn','RunningBtn','RunningMenu','NameBox','ProcBox','AddBtn','Message') {
    $ui[$n] = $window.FindName($n)
}
if (Test-Path $IconFile) {
    # Load from memory so the .ico isn't locked and a reinstall can replace it
    try { $window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([IO.MemoryStream]::new([IO.File]::ReadAllBytes($IconFile)), 'None', 'OnLoad') } catch {}
}

$games = [System.Collections.ObjectModel.ObservableCollection[object]]::new()

function Show-Message([string]$text, [string]$color = '#FF8A9B') {
    $ui.Message.Text = $text
    $ui.Message.Foreground = [Windows.Media.BrushConverter]::new().ConvertFromString($color)
    $ui.Message.Visibility = if ($text) { 'Visible' } else { 'Collapsed' }
}

function New-GameItem([string]$name, [string]$process) {
    $p = $process -replace '\.exe$', ''
    [pscustomobject]@{ name = $name; process = $p; exe = "$p.exe" }
}

function Get-StoredGames {
    try {
        $data = Get-Content $GamesFile -Raw -ErrorAction Stop | ConvertFrom-Json
        return @($data.games | ForEach-Object { New-GameItem $_.name $_.process })
    } catch {
        return @(New-GameItem 'Star Citizen' 'StarCitizen')
    }
}

function Save-Games {
    $out = [pscustomobject]@{ games = @($games | ForEach-Object { [pscustomobject]@{ name = $_.name; process = $_.process } }) }
    try {
        $out | ConvertTo-Json -Depth 4 | Set-Content -Path $GamesFile -Encoding UTF8 -ErrorAction Stop
        return $true
    } catch {
        Show-Message "Couldn't save the game list. Run Install.cmd again to fix permissions. ($($_.Exception.Message))"
        return $false
    }
}

function Update-List {
    $ui.EmptyText.Visibility = if ($games.Count) { 'Collapsed' } else { 'Visible' }
}

function Update-Status {
    $brush = [Windows.Media.BrushConverter]::new()
    $st = $null
    try { $st = Get-Content $StatusFile -Raw -ErrorAction Stop | ConvertFrom-Json } catch {}
    $fresh = $st -and ((Get-Date) - [datetime]$st.time).TotalSeconds -lt 20
    if (-not $fresh) {
        $ui.StatusDot.Fill = $brush.ConvertFromString('#FFB547')
        $ui.StatusTitle.Text = 'Background watcher not running'
        $ui.StatusDetail.Text = 'Run Install.cmd, or restart your PC if you just installed.'
    } elseif ($st.trackerOn) {
        $ui.StatusDot.Fill = $brush.ConvertFromString('#3EE07A')
        $ui.StatusTitle.Text = 'Eye tracker ON'
        $ui.StatusDetail.Text = "$($st.game) is running."
    } else {
        $ui.StatusDot.Fill = $brush.ConvertFromString('#6B8BAD')
        $ui.StatusTitle.Text = 'Eye tracker OFF'
        $ui.StatusDetail.Text = 'It turns on when you launch one of your games.'
    }
}

function Set-AddFields([string]$name, [string]$process) {
    $ui.NameBox.Text = $name
    $ui.ProcBox.Text = ($process -replace '\.exe$', '') + '.exe'
    Show-Message ''
    $ui.NameBox.Focus() | Out-Null
    $ui.NameBox.SelectAll()
}

# Remove buttons (bubbled click from the list)
$ui.GameList.AddHandler([Windows.Controls.Button]::ClickEvent, [Windows.RoutedEventHandler]{
    param($s, $e)
    $item = $e.OriginalSource.Tag
    if ($item) {
        [void]$games.Remove($item)
        if (Save-Games) { Show-Message "Removed $($item.name)." '#8FB0CF' }
        Update-List
    }
})

$ui.BrowseBtn.Add_Click({
    $dlg = [System.Windows.Forms.OpenFileDialog]::new()
    $dlg.Filter = 'Programs (*.exe)|*.exe'
    $dlg.Title = 'Choose the game''s .exe file'
    if ($dlg.ShowDialog() -eq 'OK') {
        $info = [Diagnostics.FileVersionInfo]::GetVersionInfo($dlg.FileName)
        $base = [IO.Path]::GetFileNameWithoutExtension($dlg.FileName)
        $name = @($info.ProductName, $info.FileDescription, $base) | Where-Object { $_ -and $_.Trim() } | Select-Object -First 1
        Set-AddFields $name.Trim() $base
    }
})

$ui.RunningBtn.Add_Click({
    $menu = $ui.RunningMenu
    $menu.Items.Clear()
    $self = $PID
    $procs = Get-Process | Where-Object { $_.MainWindowTitle -and $_.Id -ne $self } |
             Sort-Object ProcessName -Unique | Sort-Object MainWindowTitle
    if (-not $procs) {
        $mi = [Windows.Controls.MenuItem]::new(); $mi.Header = 'No apps with windows found'; $mi.IsEnabled = $false
        [void]$menu.Items.Add($mi)
    }
    foreach ($p in $procs) {
        $mi = [Windows.Controls.MenuItem]::new()
        $title = $p.MainWindowTitle; if ($title.Length -gt 45) { $title = $title.Substring(0, 45) + [char]0x2026 }
        $mi.Header = "$title  ($($p.ProcessName).exe)"
        $mi.Tag = $p
        $mi.Add_Click({
            param($s, $e)
            $pp = $s.Tag
            $desc = try { $pp.MainModule.FileVersionInfo.ProductName } catch { $null }
            Set-AddFields ($(if ($desc) { $desc.Trim() } else { $pp.ProcessName })) $pp.ProcessName
        })
        [void]$menu.Items.Add($mi)
    }
    $menu.PlacementTarget = $ui.RunningBtn
    $menu.Placement = 'Bottom'
    $menu.IsOpen = $true
})

$ui.AddBtn.Add_Click({
    $name = $ui.NameBox.Text.Trim()
    $proc = ($ui.ProcBox.Text.Trim() -replace '\.exe$', '')
    if (-not $proc) { Show-Message 'Enter the game''s process name, for example StarCitizen.exe.'; return }
    if ($proc -notmatch '^[\w.\- ]+$') { Show-Message 'The process name can only contain letters, numbers, spaces, dots, dashes and underscores.'; return }
    if ($games | Where-Object { $_.process -ieq $proc }) { Show-Message "$proc.exe is already in your list."; return }
    if (-not $name) { $name = $proc }
    $item = New-GameItem $name $proc
    $games.Add($item)
    if (Save-Games) {
        $ui.NameBox.Text = ''; $ui.ProcBox.Text = ''
        Show-Message "Added $name. The tracker will turn on when it runs." '#3EE07A'
    } else {
        [void]$games.Remove($item)
    }
    Update-List
})

foreach ($g in Get-StoredGames) { $games.Add($g) }
$ui.GameList.ItemsSource = $games
Update-List
Update-Status

$timer = [Windows.Threading.DispatcherTimer]::new()
$timer.Interval = [TimeSpan]::FromSeconds(2)
$timer.Add_Tick({ Update-Status })
$timer.Start()

if ($RenderTo) {
    $window.Add_ContentRendered({
        $window.Dispatcher.Invoke([action]{}, 'ApplicationIdle')
        $dpi = [Windows.Media.VisualTreeHelper]::GetDpi($window)
        $content = $window.Content
        $m = $content.Margin.Left
        $cw = $content.ActualWidth + 2 * $m; $ch = $content.ActualHeight + 2 * $m
        $w = [int]($cw * $dpi.DpiScaleX); $h = [int]($ch * $dpi.DpiScaleY)
        $bmp = [Windows.Media.Imaging.RenderTargetBitmap]::new($w, $h, 96 * $dpi.DpiScaleX, 96 * $dpi.DpiScaleY, [Windows.Media.PixelFormats]::Pbgra32)
        $vis = [Windows.Media.DrawingVisual]::new()
        $ctx = $vis.RenderOpen()
        $ctx.DrawRectangle($window.Background, $null, [Windows.Rect]::new(0, 0, $cw, $ch))
        $ctx.DrawRectangle([Windows.Media.VisualBrush]::new($content), $null, [Windows.Rect]::new($m, $m, $content.ActualWidth, $content.ActualHeight))
        $ctx.Close()
        $bmp.Render($vis)
        $enc = [Windows.Media.Imaging.PngBitmapEncoder]::new()
        $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
        $fs = [IO.File]::Create($RenderTo); $enc.Save($fs); $fs.Close()
        $window.Close()
    })
}

[void]$window.ShowDialog()
