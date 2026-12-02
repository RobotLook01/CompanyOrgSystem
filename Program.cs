// （...前半の using や AddControllers()、ForwardedHeadersOptions の設定はそのまま...）

builder.Services.Configure<ForwardedHeadersOptions>(options =>
{
    options.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
    options.KnownNetworks.Clear();
    options.KnownProxies.Clear();
});

// =============================================================
// 🌟【追記①】YARP（リバースプロキシ）のサービス登録
// =============================================================
builder.Services.AddReverseProxy()
    .LoadFromConfig(builder.Configuration.GetSection("ReverseProxy"));


// 💡 2. アプリケーションのビルド（これもファイル内で絶対に1回だけです）
var app = builder.Build();


// （...中略：UseForwardedHeaders 〜 UseAuthorization まではそのまま...）


// =============================================================
// 💡 4. URL・エンドポイントのマッピング（住所の登録）
// =============================================================

// Fetch API（/Product/GetImage など）の動的ルートを開通させます
app.MapControllers();

// 🏠メニューバー「HOME」などの通常画面のルート規則
app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

// =============================================================
// 🌟【追記②】/english/ で始まるリクエストをPython側へ転送する
// =============================================================
app.MapReverseProxy();

// =============================================================
// 💡 4. URL・エンドポイントのマッピング（住所の登録）
// =============================================================

// Fetch API（/Product/GetImage など）の動的ルートを開通させます
app.MapControllers();

// 🏠メニューバー「HOME」などの通常画面のルート規則
app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

// 🌟 /english/ で始まるリクエストをPython側へ転送する
app.MapReverseProxy();


// --- 💡 最下部：try と catch が必ずセットになっている必要があります ---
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
