#import <UIKit/UIKit.h>
#import <substrate.h>
#import <stdio.h>
#import <time.h>
#import <string.h>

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

// 关键：用 NSString 格式化（支持 %@），而不是 vsnprintf
static void sgh_log(NSString *fmt, ...) {
    @autoreleasepool {
        va_list ap;
        va_start(ap, fmt);
        NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:ap];
        va_end(ap);
        time_t t = time(NULL);
        struct tm tmv; localtime_r(&t, &tmv);
        NSString *line = [NSString stringWithFormat:@"[%02d:%02d:%02d] %@\n",
                          tmv.tm_hour, tmv.tm_min, tmv.tm_sec, msg];
        NSString *path = sgh_pickLogPath();
        FILE *f = fopen(path.fileSystemRepresentation, "a");
        if (f) { fputs(line.UTF8String, f); fclose(f); }
        NSLog(@"[SGProHack] %@", msg);
    }
}

static const char *kIvars[] = {
    "productRequest", "productsRequestCompletion", "purchaseCompletion",
    "availableProducts", "finishedSuccessfulTransactions", "onRestoreCompletion"
};

// 安全读 ivar 原始 8 字节（避免对 closure/非对象 ivar 调 [v class] 崩溃）
static void sgh_dump(id obj, const char *tag) {
    if (!obj) { sgh_log(@"[%s] obj=nil", tag); return; }
    Class cls = object_getClass(obj);
    sgh_log(@"[%s] self=%p class=%@", tag, obj, NSStringFromClass(cls));
    for (int i = 0; i < 6; i++) {
        Ivar iv = class_getInstanceVariable(cls, kIvars[i]);
        if (!iv) { sgh_log(@"[%s] %s <no ivar>", tag, kIvars[i]); continue; }
        ptrdiff_t off = ivar_getOffset(iv);
        uint64_t raw = 0;
        memcpy(&raw, (uint8_t *)(__bridge void *)obj + off, sizeof(raw));
        if (raw == 0) {
            sgh_log(@"[%s] %-32s @+0x%02lx = 0x0 (nil)", tag, kIvars[i], (long)off);
        } else {
            sgh_log(@"[%s] %-32s @+0x%02lx = 0x%llx", tag, kIvars[i], (long)off, (unsigned long long)raw);
        }
    }
}

%hook _TtC5SGIAP12SGIAPManager

- (void)productsRequest:(id)request didReceiveResponse:(id)response {
    sgh_log(@"productsRequest:didReceiveResponse: self=%p", self);
    sgh_dump(self, "productsResp");
    %orig;
}

- (void)paymentQueue:(id)queue updatedTransactions:(id)transactions {
    sgh_log(@"paymentQueue:updatedTransactions: self=%p tx=%@", self, transactions);
    sgh_dump(self, "payment");
    %orig;
}

- (void)paymentQueueRestoreCompletedTransactionsFinished:(id)queue {
    sgh_log(@"restoreFinished self=%p", self);
    sgh_dump(self, "restore");
    %orig;
}

%end

%ctor {
    Class cls = NSClassFromString(@"_TtC5SGIAP12SGIAPManager");
    sgh_log(@"loaded. class=%p name=%@ sel_isSGPro=%p logPath=%@",
            cls, NSStringFromClass(cls), @selector(isSGPro), sgh_pickLogPath());
}