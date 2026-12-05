#import <UIKit/UIKit.h>
#import <substrate.h>

// SGIAPManager 的 6 个 ivar（从二进制解析得出，偏移 0x8/0x10/0x20/0x30/0x38/0x40）
static const char *kIvars[] = {
    "productRequest", "productsRequestCompletion", "purchaseCompletion",
    "availableProducts", "finishedSuccessfulTransactions", "onRestoreCompletion"
};

static void sgh_dump(id obj, const char *tag) {
    if (!obj) return;
    Class cls = object_getClass(obj);
    NSLog(@"[SGProHack][%s] self=%p class=%@", tag, obj, NSStringFromClass(cls));
    for (int i = 0; i < 6; i++) {
        Ivar iv = class_getInstanceVariable(cls, kIvars[i]);
        if (!iv) {
            NSLog(@"[SGProHack][%s] %s <no ivar>", tag, kIvars[i]);
            continue;
        }
        id v = object_getIvar(obj, iv);
        NSLog(@"[SGProHack][%s] %s = %@ <%@>", tag, kIvars[i], v, [v class]);
    }
}

%hook _TtC5SGIAP12SGIAPManager

- (void)productsRequest:(id)request didReceiveResponse:(id)response {
    NSLog(@"[SGProHack] productsRequest:didReceiveResponse: self=%p", self);
    sgh_dump(self, "productsResp");
    %orig;
}

- (void)paymentQueue:(id)queue updatedTransactions:(id)transactions {
    NSLog(@"[SGProHack] paymentQueue:updatedTransactions: self=%p tx=%@", self, transactions);
    sgh_dump(self, "payment");
    %orig;
}

- (void)paymentQueueRestoreCompletedTransactionsFinished:(id)queue {
    NSLog(@"[SGProHack] restoreFinished self=%p", self);
    sgh_dump(self, "restore");
    %orig;
}

%end

%ctor {
    Class cls = NSClassFromString(@"_TtC5SGIAP12SGIAPManager");
    NSLog(@"[SGProHack] loaded. SGIAPManager class=%p isSGPro sel=%p",
          cls, @selector(isSGPro));
}