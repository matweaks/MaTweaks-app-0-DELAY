using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using ZeroDelay.ViewModels;

namespace ZeroDelay;

public partial class MainWindow : Window
{
    private readonly Dictionary<string, (Button Tab, FrameworkElement Panel)> _tabs;
    private Button? _activeTab;
    private MainViewModel? VM => DataContext as MainViewModel;
    
    public MainWindow()
    {
        InitializeComponent();
        
        _tabs = new Dictionary<string, (Button, FrameworkElement)>
        {
            ["Dashboard"] = (TabDashboard, PanelDashboard),
            ["Optimize"] = (TabOptimize, PanelOptimize),
            ["Profiles"] = (TabProfiles, PanelProfiles),
            ["Benchmark"] = (TabBenchmark, PanelBenchmark),
            ["Network"] = (TabNetwork, PanelNetwork),
            ["Log"] = (TabLog, PanelLog),
        };
        _activeTab = TabDashboard;
    }
    
    private void SwitchTab(string name)
    {
        foreach (var (tab, panel) in _tabs.Values)
        {
            tab.Style = (Style)FindResource("TabButton");
            tab.BorderBrush = new SolidColorBrush(Colors.Transparent);
            panel.Visibility = Visibility.Collapsed;
        }
        
        if (_tabs.TryGetValue(name, out var target))
        {
            target.Tab.Style = (Style)FindResource("TabButtonActive");
            target.Tab.BorderBrush = (Brush)FindResource("AccentBrush");
            target.Panel.Visibility = Visibility.Visible;
            _activeTab = target.Tab;
        }
    }
    
    private void TabDashboard_Click(object sender, RoutedEventArgs e) => SwitchTab("Dashboard");
    private void TabOptimize_Click(object sender, RoutedEventArgs e) => SwitchTab("Optimize");
    private void TabProfiles_Click(object sender, RoutedEventArgs e) => SwitchTab("Profiles");
    private void TabBenchmark_Click(object sender, RoutedEventArgs e) => SwitchTab("Benchmark");
    private void TabNetwork_Click(object sender, RoutedEventArgs e) => SwitchTab("Network");
    private void TabLog_Click(object sender, RoutedEventArgs e) => SwitchTab("Log");
    
    private void Window_MouseLeftButtonDown(object sender, MouseButtonEventArgs e)
    {
        if (e.LeftButton == MouseButtonState.Pressed) DragMove();
    }
    
    private void Minimize_Click(object sender, RoutedEventArgs e) => WindowState = WindowState.Minimized;
    private void Maximize_Click(object sender, RoutedEventArgs e)
    {
        WindowState = WindowState == WindowState.Maximized ? WindowState.Normal : WindowState.Maximized;
    }
    private void Close_Click(object sender, RoutedEventArgs e) => Application.Current.Shutdown();
    
    private void CloseBtn_MouseEnter(object sender, MouseEventArgs e)
    {
        if (sender is Button btn) btn.Background = new SolidColorBrush(Color.FromRgb(0xE8, 0x11, 0x23));
    }
    private void CloseBtn_MouseLeave(object sender, MouseEventArgs e)
    {
        if (sender is Button btn) btn.Background = Brushes.Transparent;
    }
    
    private void SafeMode_Click(object sender, MouseButtonEventArgs e)
    {
        if (VM == null) return;
        VM.AggressiveMode = false;
        BorderSafe.BorderBrush = (Brush)FindResource("SuccessBrush");
        BorderAggressive.BorderBrush = (Brush)FindResource("BorderBrush");
    }
    
    private void AggressiveMode_Click(object sender, MouseButtonEventArgs e)
    {
        if (VM == null) return;
        VM.AggressiveMode = true;
        BorderAggressive.BorderBrush = (Brush)FindResource("DangerBrush");
        BorderSafe.BorderBrush = (Brush)FindResource("BorderBrush");
    }
}
