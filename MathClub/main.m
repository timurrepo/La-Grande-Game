#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

@interface ClubController : UIViewController <WKUIDelegate, WKNavigationDelegate, WKScriptMessageHandler, UIDocumentPickerDelegate>
@property(nonatomic,strong) WKWebView *web;
@property(nonatomic,strong) NSURL *storeURL;
@end

@interface Bridge : NSObject <WKScriptMessageHandler>
@property(nonatomic,weak) ClubController *owner;
@end
@implementation Bridge
- (void)userContentController:(WKUserContentController *)controller didReceiveScriptMessage:(WKScriptMessage *)message {
    [self.owner userContentController:controller didReceiveScriptMessage:message];
}
@end

@implementation ClubController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.whiteColor;
    NSFileManager *fm = NSFileManager.defaultManager;
    NSURL *dir = [fm URLForDirectory:NSApplicationSupportDirectory inDomain:NSUserDomainMask appropriateForURL:nil create:YES error:nil];
    self.storeURL = [dir URLByAppendingPathComponent:@"progress.json"];
    WKWebViewConfiguration *config = [WKWebViewConfiguration new];
    Bridge *bridge = [Bridge new];
    bridge.owner = self;
    [config.userContentController addScriptMessageHandler:bridge name:@"club"];
    self.web = [[WKWebView alloc] initWithFrame:CGRectZero configuration:config];
    self.web.navigationDelegate = self;
    self.web.UIDelegate = self;
    self.web.translatesAutoresizingMaskIntoConstraints = NO;
    self.web.scrollView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    if (@available(iOS 11.0, *)) {
        self.web.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    } else {
        self.automaticallyAdjustsScrollViewInsets = NO;
    }
    [self.view addSubview:self.web];
    if (@available(iOS 11.0, *)) {
        UILayoutGuide *g = self.view.safeAreaLayoutGuide;
        [NSLayoutConstraint activateConstraints:@[
            [self.web.topAnchor constraintEqualToAnchor:g.topAnchor],
            [self.web.bottomAnchor constraintEqualToAnchor:g.bottomAnchor],
            [self.web.leadingAnchor constraintEqualToAnchor:g.leadingAnchor],
            [self.web.trailingAnchor constraintEqualToAnchor:g.trailingAnchor]
        ]];
    } else {
        // iOS 9–10: нет safe area — привязываемся к top/bottom layout guide
        [NSLayoutConstraint activateConstraints:@[
            [self.web.topAnchor constraintEqualToAnchor:self.topLayoutGuide.bottomAnchor],
            [self.web.bottomAnchor constraintEqualToAnchor:self.bottomLayoutGuide.topAnchor],
            [self.web.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
            [self.web.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor]
        ]];
    }
    [self loadClub];
}
- (void)loadClub {
    WKUserContentController *controller = self.web.configuration.userContentController;
    [controller removeAllUserScripts];
    NSData *data = [NSData dataWithContentsOfURL:self.storeURL];
    if (data) {
        NSString *source = [NSString stringWithFormat:@"window.savedClub='%@';",[data base64EncodedStringWithOptions:0]];
        [controller addUserScript:[[WKUserScript alloc] initWithSource:source injectionTime:WKUserScriptInjectionTimeAtDocumentStart forMainFrameOnly:YES]];
    }
    NSURL *url = [NSBundle.mainBundle URLForResource:@"index" withExtension:@"html" subdirectory:@"Web"];
    [self.web loadFileURL:url allowingReadAccessToURL:url.URLByDeletingLastPathComponent];
}
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)webView { [self loadClub]; }
- (void)webView:(WKWebView *)wv decidePolicyForNavigationAction:(WKNavigationAction *)action decisionHandler:(void (^)(WKNavigationActionPolicy))done {
    done(action.request.URL.isFileURL && action.targetFrame.isMainFrame ? WKNavigationActionPolicyAllow : WKNavigationActionPolicyCancel);
}
- (void)showMessage:(NSString *)s completion:(void (^)(void))done {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Матклуб" message:s preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Хорошо" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){ if(done) done(); }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)webView:(WKWebView *)webView runJavaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(void))done {
    [self showMessage:message completion:done];
}
- (void)webView:(WKWebView *)webView runJavaScriptConfirmPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(BOOL))done {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Матклуб" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:^(UIAlertAction *a){ done(NO); }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Да" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){ done(YES); }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)webView:(WKWebView *)webView runJavaScriptTextInputPanelWithPrompt:(NSString *)prompt defaultText:(NSString *)value initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(NSString *))done {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:prompt message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field){ field.text = value; }];
    UITextField *input = alert.textFields.firstObject;
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:^(UIAlertAction *a){ done(nil); }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Начать" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){ done(input.text); }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)userContentController:(WKUserContentController *)controller didReceiveScriptMessage:(WKScriptMessage *)message {
    if (!message.frameInfo.isMainFrame || ![message.body isKindOfClass:NSDictionary.class]) return;
    NSString *action = message.body[@"action"];
    if ([action isEqual:@"import"]) {
        UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[@"public.json",@"public.text"] inMode:UIDocumentPickerModeImport];
        picker.delegate = self;
        [self presentViewController:picker animated:YES completion:nil];
        return;
    }
    NSString *json = message.body[@"data"];
    if (![json isKindOfClass:NSString.class]) return;
    NSData *data = [json dataUsingEncoding:NSUTF8StringEncoding];
    BOOL share = [action isEqual:@"share"];
    NSURL *target = share ? [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"MathClub.json"]] : self.storeURL;
    if (!target || ![data writeToURL:target options:NSDataWritingAtomic error:nil]) {
        [self showMessage:@"Не удалось сохранить данные. Проверь свободное место." completion:nil];
        return;
    }
    if (share) {
        UIActivityViewController *sheet = [[UIActivityViewController alloc] initWithActivityItems:@[target] applicationActivities:nil];
        sheet.popoverPresentationController.sourceView = self.view;
        sheet.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds),CGRectGetMidY(self.view.bounds),1,1);
        [self presentViewController:sheet animated:YES completion:nil];
    }
}
- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentAtURL:(NSURL *)url {
    [self documentPicker:picker didPickDocumentsAtURLs:@[url]];
}
- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSData *data = [NSData dataWithContentsOfURL:urls.firstObject options:NSDataReadingMappedIfSafe error:nil];
    if (!data.length || data.length > 32*1024*1024) {
        [self showMessage:@"Нужна копия Матклуба в формате JSON до 32 МБ." completion:nil];
        return;
    }
    NSString *js = [NSString stringWithFormat:@"importClub('%@')",[data base64EncodedStringWithOptions:0]];
    [self.web evaluateJavaScript:js completionHandler:nil];
}
@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation AppDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [ClubController new];
    [self.window makeKeyAndVisible];
    return YES;
}
@end
int main(int argc, char *argv[]) {
    @autoreleasepool { return UIApplicationMain(argc,argv,nil,NSStringFromClass(AppDelegate.class)); }
}
