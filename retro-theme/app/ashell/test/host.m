// Stands in for a-Shell in the simulator: one window, Python inside the app, its address scheme, and a command queue.
#import <Python/Python.h>
#import <UIKit/UIKit.h>

@interface SceneDelegate : UIResponder <UIWindowSceneDelegate>
@property (strong, nonatomic) UIWindow *window;
@end
@implementation SceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
  self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
  UIViewController *terminal = [UIViewController new];
  terminal.view.backgroundColor = UIColor.systemTealColor;
  self.window.rootViewController = terminal;
  [self.window makeKeyAndVisible];
  static dispatch_once_t once;
  dispatch_once(&once, ^{ [NSThread detachNewThreadWithBlock:^{
    NSString *home = [NSBundle.mainBundle.resourcePath stringByAppendingPathComponent:@"python"];
    PyConfig config; PyConfig_InitPythonConfig(&config);
    config.buffered_stdio = 0; config.write_bytecode = 0;
    PyConfig_SetBytesString(&config, &config.home, home.UTF8String);
    PyStatus status = Py_InitializeFromConfig(&config);
    if (PyStatus_Exception(status)) { printf("TEST fail python: %s\n", status.err_msg); exit(1); }
    NSString *drive = [NSBundle.mainBundle pathForResource:@"drive" ofType:@"py"];
    PyRun_SimpleFile(fopen(drive.UTF8String, "r"), "drive.py");
    fflush(stdout); exit(0);
  }]; });
}
- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)contexts {
  printf("QUEUED %s\n", contexts.anyObject.URL.absoluteString.UTF8String); fflush(stdout);
}
@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@end
@implementation AppDelegate
@end

int main(int argc, char **argv) {
  setenv("TERM_PROGRAM", "a-Shell", 1); setenv("APPNAME", "a-Shell-mini", 1);
  setenv("HOME", NSHomeDirectory().UTF8String, 1);
  @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(AppDelegate.class)); }
}
