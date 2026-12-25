#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>

// MinhAnhModzRedirect: Open the group only on the first launch after installation.
// Does not change game content. No swizzling, no new UIWindow, no UI from constructor.

static NSString *const MADidOpenKey = @"com.minhanhmod.redirect.modz.didOpen.v1";
static NSString *const MAURLString = @"https://t.me/minhanhmodz";
static BOOL MAOpening = NO;
static unsigned MAReadyChecks = 0;

static UIWindow *MAReadyWindow(UIApplication *app) {
    UIWindow *w = app.keyWindow;
    if (w && !w.hidden && w.rootViewController && w.rootViewController.viewIfLoaded.window)
        return w;
    if (@available(iOS 13, *)) {
        for (UIScene *scene in app.connectedScenes) {
            if (![scene isKindOfClass:[UIWindowScene class]]) continue;
            UIWindowScene *ws = (UIWindowScene *)scene;
            if (ws.activationState != UISceneActivationStateForegroundActive) continue;
            for (UIWindow *candidate in ws.windows) {
                if (candidate.isKeyWindow && !candidate.hidden &&
                    candidate.rootViewController &&
                    candidate.rootViewController.viewIfLoaded.window)
                    return candidate;
            }
        }
    }
    for (UIWindow *candidate in app.windows) {
        if (!candidate.hidden && candidate.rootViewController &&
            candidate.rootViewController.viewIfLoaded.window)
            return candidate;
    }
    return nil;
}

static void MAMarkDone(void) {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:MADidOpenKey];
}

static void MAOfferManualLink(UIWindow *window) {
    UIViewController *top = window.rootViewController;
    if (!top) { MAOpening = NO; return; }
    for (NSUInteger i = 0; i < 12 && top.presentedViewController; i++)
        top = top.presentedViewController;
    if (!top.viewIfLoaded.window) { MAOpening = NO; return; }

    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"MinhAnhMod"
                                            message:@"Nhấn Vào Nhóm để mở Telegram."
                                     preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Đóng"
                                            style:UIAlertActionStyleCancel
                                          handler:^(UIAlertAction *action) {
        (void)action;
        MAMarkDone();
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Vào Nhóm"
                                            style:UIAlertActionStyleDefault
                                          handler:^(UIAlertAction *action) {
        (void)action;
        MAMarkDone();
        NSURL *url = [NSURL URLWithString:MAURLString];
        [[UIApplication sharedApplication] openURL:url options:@{}
                                 completionHandler:^(BOOL success) {
            if (!success) {
                [UIPasteboard generalPasteboard].string = MAURLString;
                NSLog(@"[MinhAnhModzRedirect] Browser open denied; URL copied.");
            }
        }];
    }]];
    [top presentViewController:alert animated:YES completion:nil];
}

static void MATick(void) {
    @autoreleasepool {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:MADidOpenKey]) return;
        if (MAOpening) return;

        UIApplication *app = [UIApplication sharedApplication];
        UIWindow *window = MAReadyWindow(app);
        if (app.applicationState == UIApplicationStateActive && window && ++MAReadyChecks >= 3) {
            MAOpening = YES;
            NSURL *url = [NSURL URLWithString:MAURLString];
            NSLog(@"[MinhAnhModzRedirect] Attempting %@", url);
            [app openURL:url options:@{} completionHandler:^(BOOL success) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (success) {
                        MAMarkDone();
                        NSLog(@"[MinhAnhModzRedirect] Opened successfully.");
                    } else {
                        NSLog(@"[MinhAnhModzRedirect] iOS denied automatic redirect; offering a button.");
                        MAOfferManualLink(window);
                    }
                });
            }];
        } else {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC),
                           dispatch_get_main_queue(), ^{ MATick(); });
        }
    }
}

__attribute__((constructor))
static void MAStart(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC),
                   dispatch_get_main_queue(), ^{ MATick(); });
}
