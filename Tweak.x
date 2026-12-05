#import <UIKit/UIKit.h>
#import <substrate.h>
#import <stdio.h>
#import <stdarg.h>
#import <time.h>

// 日志文件：优先 App Documents，其次 /tmp、/var/jb/tmp
static NSString *g_logPath = nil;

static NSString *sgh_pickLogPath(void) {
    if (g_logPath) return g_logPath;
    NSMutableArray *cands = [NSMutableArray array];
    NSArray *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    if (docs.count) [cands addObject:[docs.firstObject stringByAppendingPathComponent:@"sgprohack.log"]];
    [cands addObject:@"/tmp/sgprohack.log"];
    [cands addObject:@"/var/jb/tmp/sgprohack.log"];
    for (NSString *p in cands) {
        FILE *f = fopen(p.fileSystemRepresentation, "a");
        if (f) { fclose(f); g_logPath = p; return p; }
    }
    g_logPath = cands.firstObject;
    return g_logPath;
}

static void sgh_log(const char *fmt, ...) {
    @autoreleasepool {
        char buf[2048];
        va_list ap; va_start(ap, fmt);
        vsnprintf(buf, sizeof(buf), fmt, ap);
        va_end(ap);
        NSString *path = sgh_pickLogPath();
        FILE *f = fopen(path.fileSystemRepresentation, "a");
        if (f) {
            time_t t = time(NULL);
            struct tm tmv; localtime_r(&t, &tmv);
            fprintf(f, "[%02d:%02d:%02d] %s\n", tmv.tm_hour, tmv.tm_min, tmv.tm_sec, buf);
            fflush(f); fclose(f);
        }
        NSLog(@"[SGProHack] %s", buf);
    }
}

static const char *kIvars[] = {
    "productRequest", "productsRequestCompletion", "purchaseCompletion",
    "availableProducts", "finishedSuccessfulTransactions", "onRestoreCompletion"
};

static void sgh_dump(id obj, const char *tag) {
    if (!obj) { sgh_log("[%s] obj=nil", tag); return; }
    Class cls = object_getClass(obj);
    sgh_log("[%s] self=%p class=%@", tag, obj, NSStringFromClass(cls));
    for (int i = 0; i < 6; i++) {
        Ivar iv = class_getInstanceVariable(cls, kIvars[i]);
        if (!iv) { sgh_log("[%s] %s <no ivar>", tag, kIvars[i]); continue; }
        id v = object_getIvar(obj, iv);
        sgh_log("[%s] %s = %@ <%@>", tag, kIvars[i], v, [v class]);
    }
}

%hook _TtC5SGIAP12SGIAPManager

- (void)productsRequest:(id)request didReceiveResponse:(id)response {
    sgh_log("productsRequest:didReceiveResponse: self=%p", self);
    sgh_dump(self, "productsResp");
    %orig;
}

- (void)paymentQueue:(id)queue updatedTransactions:(id)transactions {
    sgh_log("paymentQueue:updatedTransactions: self=%p tx=%@", self, transactions);
    sgh_dump(self, "payment");
    %orig;
}

- (void)paymentQueueRestoreCompletedTransactionsFinished:(id)queue {
    sgh_log("restoreFinished self=%p", self);
    sgh_dump(self, "restore");
    %orig;
}

%end

%ctor {
    Class cls = NSClassFromString(@"_TtC5SGIAP12SGIAPManager");
    sgh_log("loaded. class=%p isSGPro sel=%p logPath=%@", cls, @selector(isSGPro), sgh_pickLogPath());
}