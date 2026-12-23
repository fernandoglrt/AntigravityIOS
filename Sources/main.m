#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

@interface AntigravityVC : UIViewController <WKScriptMessageHandler, WKNavigationDelegate>
@property (nonatomic, strong) WKWebView *webView;
@end

@implementation AntigravityVC

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleLightContent;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:11.0/255.0 green:13.0/255.0 blue:18.0/255.0 alpha:1.0];

    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    WKUserContentController *ucc = [[WKUserContentController alloc] init];
    [ucc addScriptMessageHandler:self name:@"nativeFetch"];
    config.userContentController = ucc;
    config.allowsInlineMediaPlayback = YES;

    self.webView = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:config];
    self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.webView.backgroundColor = self.view.backgroundColor;
    self.webView.opaque = NO;
    self.webView.scrollView.backgroundColor = self.view.backgroundColor;
    self.webView.scrollView.bounces = NO;
    self.webView.navigationDelegate = self;
    [self.view addSubview:self.webView];

    NSString *htmlPath = [[NSBundle mainBundle] pathForResource:@"app" ofType:@"html"];
    if (htmlPath) {
        NSString *html = [NSString stringWithContentsOfFile:htmlPath encoding:NSUTF8StringEncoding error:nil];
        [self.webView loadHTMLString:html baseURL:[NSURL URLWithString:@"https://antigravity.local/"]];
    } else {
        [self.webView loadHTMLString:@"<body style='background:#0b0d12;color:#fff;font-family:-apple-system;padding:40px'>Erro: app.html não encontrado no bundle.</body>" baseURL:nil];
    }
}

- (void)userContentController:(WKUserContentController *)userContentController didReceiveScriptMessage:(WKScriptMessage *)message {
    if (![message.name isEqualToString:@"nativeFetch"]) return;
    if (![message.body isKindOfClass:[NSDictionary class]]) return;

    NSDictionary *reqDict = (NSDictionary *)message.body;
    NSString *reqId = reqDict[@"id"] ?: @"";
    NSString *urlStr = reqDict[@"url"] ?: @"";
    NSString *method = reqDict[@"method"] ?: @"POST";
    NSDictionary *headers = [reqDict[@"headers"] isKindOfClass:[NSDictionary class]] ? reqDict[@"headers"] : @{};
    NSString *bodyStr = [reqDict[@"body"] isKindOfClass:[NSString class]] ? reqDict[@"body"] : nil;

    NSURL *url = [NSURL URLWithString:urlStr];
    if (!url) {
        [self deliverResultForId:reqId status:0 text:@"" error:@"URL inválida"];
        return;
    }

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    req.HTTPMethod = method;
    req.timeoutInterval = 60.0;
    for (NSString *key in headers) {
        id val = headers[key];
        if ([val isKindOfClass:[NSString class]]) {
            [req setValue:(NSString *)val forHTTPHeaderField:key];
        }
    }
    if (bodyStr) {
        req.HTTPBody = [bodyStr dataUsingEncoding:NSUTF8StringEncoding];
    }

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) {
                [self deliverResultForId:reqId status:0 text:@"" error:error.localizedDescription ?: @"Erro de rede"];
                return;
            }
            NSInteger status = 0;
            if ([response isKindOfClass:[NSHTTPURLResponse class]]) {
                status = ((NSHTTPURLResponse *)response).statusCode;
            }
            NSString *text = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"";
            [self deliverResultForId:reqId status:status text:(text ?: @"") error:nil];
        });
    }];
    [task resume];
}

- (void)deliverResultForId:(NSString *)reqId status:(NSInteger)status text:(NSString *)text error:(NSString *)errorMsg {
    NSMutableDictionary *payload = [NSMutableDictionary dictionary];
    payload[@"id"] = reqId ?: @"";
    payload[@"status"] = @(status);
    payload[@"text"] = text ?: @"";
    if (errorMsg) {
        payload[@"error"] = errorMsg;
    }
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:payload options:0 error:nil];
    if (!jsonData) return;
    NSString *jsonStr = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
    NSString *js = [NSString stringWithFormat:@"window.__nativeFetchCallback(%@);", jsonStr];
    [self.webView evaluateJavaScript:js completionHandler:nil];
}

@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.backgroundColor = [UIColor colorWithRed:11.0/255.0 green:13.0/255.0 blue:18.0/255.0 alpha:1.0];
    self.window.rootViewController = [[AntigravityVC alloc] init];
    [self.window makeKeyAndVisible];
    return YES;
}

@end

int main(int argc, char * argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
