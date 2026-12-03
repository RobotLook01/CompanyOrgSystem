using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.AspNetCore.DataProtection;
using Yarp.ReverseProxy.Configuration;

// 💡 1. 司令塔（builder）の作成（ファイル内で絶対に1回だけ宣言します）
var builder = WebApplication.CreateBuilder(args);

// -------------------------------------------------------------
// 【セッション設定】セッション用のサービスをシステムに登録します
// -------------------------------------------------------------
builder.Services.AddDistributedMemoryCache();

builder.Services.AddSession(options =>
{
    options.IdleTimeout = TimeSpan.FromMinutes(30);
    options.Cookie.HttpOnly = true;
    options.Cookie.IsEssential = true;
});

// -------------------------------------------------------------
// 【サービス登録】各種コントローラーや便利な道具（DI）を登録します
// -------------------------------------------------------------
builder.Services.AddControllersWithViews();
builder.Services.AddControllers();
builder.Services.AddHttpContextAccessor();

// -------------------------------------------------------------
// 【スマホ・Render対策】クラウド環境（プロキシ）からの転送ヘッダーを受け入れる設定
// -------------------------------------------------------------
builder.Services.Configure<ForwardedHeadersOptions>(options =>
{
    options.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
    options.KnownNetworks.Clear();
    options.KnownProxies.Clear();
});

// -------------------------------------------------------------
// 🌟【YARP設定】/english を削らずにそのまま Streamlit へ渡す
// -------------------------------------------------------------
builder.Services.AddReverseProxy()
    .LoadFromMemory(
        new[]
        {
            new RouteConfig
            {
                RouteId = "english-ai-route",
                ClusterId = "english-ai-cluster",
                Match = new RouteMatch { Path = "/english/{**catch-all}" }
            },
            new RouteConfig
            {
                RouteId = "english-ai-root",
                ClusterId = "english-ai-cluster",
                Match = new RouteMatch { Path = "/english" }
            }
        },
        new[]
        {
            new ClusterConfig
            {
                ClusterId = "english-ai-cluster",
                Destinations = new Dictionary<string, DestinationConfig>
                {
                    { "destination1", new DestinationConfig { Address = "http://127.0.0.1:8000" } }
                }
            }
        });

// 💡 2. アプリケーションのビルド（これもファイル内で絶対に1回だけです）
var app = builder.Build();


// =============================================================
// 💡 3. ミドルウェア・パイプラインの設定（実行順序が命です！）
// =============================================================

app.UseForwardedHeaders();

Console.WriteLine("================================");
Console.WriteLine($"現在の環境: {app.Environment.EnvironmentName}");
Console.WriteLine($"MY_ENV: {app.Environment.EnvironmentName}");
Console.WriteLine("================================");

if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
    app.UseHsts();
}

app.UseHttpsRedirection();
app.UseStaticFiles();
app.UseRouting();

app.UseSession();
app.UseAuthorization();


// =============================================================
// 💡 4. URL・エンドポイントのマッピング（住所の登録）
// =============================================================

app.MapControllers();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

// 🌟 /english/ で始まるリクエストをPython側へ転送する（1回だけ記述）
app.MapReverseProxy();


// --- 💡 最下部：アプリケーションの実行開始 ---
try
{
    Console.WriteLine("=== Webアプリケーションの起動を試みます ===");
    app.Run();
}
catch (Exception ex)
{
    Console.WriteLine("==================================================");
    Console.WriteLine($"🚨 アプリケーション起動中に致命的な例外が発生しました: {ex.Message}");
    Console.WriteLine($"詳細なスタックトレース: {ex.StackTrace}");
    Console.WriteLine("==================================================");
    throw;
}

