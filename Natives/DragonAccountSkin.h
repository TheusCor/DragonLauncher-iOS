// Private implementation for LauncherProfilesViewController.m.
// Only the public Minecraft UUID leaves the launcher. Never use the Xbox photo.
#import "authenticator/BaseAuthenticator.h"
#import <UIKit/UIKit.h>

static NSString *DragonSkinUUID(id value) {
    if (![value isKindOfClass:NSString.class]) return nil;
    NSString *uuid = [[value stringByReplacingOccurrencesOfString:@"-" withString:@""] lowercaseString];
    if (uuid.length != 32 || [uuid isEqualToString:@"00000000000000000000000000000000"] ||
        [uuid rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdef"].invertedSet].location != NSNotFound) return nil;
    return uuid;
}

static NSDictionary *DragonSkinJSON(NSData *data) {
    id value = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
    return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

// Cached in memory only, including the arm geometry and a retry deadline.
@interface DragonAccountSkin : NSObject
@property(nonatomic,strong) UIImage *image;
@property(nonatomic) BOOL slim;
@property(nonatomic) NSTimeInterval refreshAfter;
@end
@implementation DragonAccountSkin
@end

@interface DragonSkinRequest : NSObject <NSURLSessionDataDelegate>
@property(atomic,strong) NSURLSessionDataTask *task;
@property(atomic) BOOL cancelled;
@property(nonatomic,copy) NSString *uuid;
@property(nonatomic,copy) void (^completion)(DragonAccountSkin *);
@property(nonatomic,strong) NSMutableData *body;
@property(nonatomic,strong) DragonAccountSkin *skin;
@end

@implementation DragonSkinRequest
- (void)cancel {
    self.cancelled = YES;
    [self.task cancel];
}

- (void)start:(NSString *)uuid completion:(void (^)(DragonAccountSkin *))completion {
    self.uuid = uuid;
    self.completion = completion;
    NSURLSessionConfiguration *config = NSURLSessionConfiguration.ephemeralSessionConfiguration;
    config.HTTPShouldSetCookies = NO;
    config.URLCredentialStorage = nil;
    config.URLCache = nil;
    config.timeoutIntervalForRequest = 8;
    config.timeoutIntervalForResource = 15;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config delegate:self delegateQueue:nil];
    NSString *path = [@"https://sessionserver.mojang.com/session/minecraft/profile/" stringByAppendingString:uuid];
    self.task = [session dataTaskWithURL:[NSURL URLWithString:path]];
    [self.task resume];
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
        willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request
        completionHandler:(void (^)(NSURLRequest *))completionHandler {
    completionHandler(nil);
}

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task
        didReceiveResponse:(NSURLResponse *)response completionHandler:(void (^)(NSURLSessionResponseDisposition))completionHandler {
    if (![response isKindOfClass:NSHTTPURLResponse.class] || ((NSHTTPURLResponse *)response).statusCode != 200 ||
        response.expectedContentLength > 262144) {
        completionHandler(NSURLSessionResponseCancel);
        return;
    }
    self.body = [NSMutableData data];
    completionHandler(NSURLSessionResponseAllow);
}

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveData:(NSData *)data {
    if (data.length > 262144 - self.body.length) {
        self.body = nil;
        [task cancel];
        return;
    }
    [self.body appendData:data];
}

// A valid textures object without SKIN clears a previous custom skin.
// A missing/invalid response preserves only the same UUID's last good result.
- (NSURL *)readProfile {
    NSDictionary *profile = DragonSkinJSON(self.body);
    if (![self.uuid isEqual:DragonSkinUUID(profile[@"id"])] ||
        ![profile[@"properties"] isKindOfClass:NSArray.class]) return nil;
    for (NSDictionary *property in profile[@"properties"]) {
        if (![property isKindOfClass:NSDictionary.class] || ![property[@"name"] isEqual:@"textures"] ||
            ![property[@"value"] isKindOfClass:NSString.class]) continue;
        NSData *data = [[NSData alloc] initWithBase64EncodedString:property[@"value"] options:0];
        NSDictionary *payload = DragonSkinJSON(data);
        NSDictionary *textures = payload[@"textures"];
        if (![self.uuid isEqual:DragonSkinUUID(payload[@"profileId"])] ||
            ![textures isKindOfClass:NSDictionary.class]) return nil;
        NSDictionary *skin = textures[@"SKIN"];
        if (!skin) {
            self.skin = [DragonAccountSkin new];
            return nil;
        }
        if (![skin isKindOfClass:NSDictionary.class] || ![skin[@"url"] isKindOfClass:NSString.class]) return nil;
        NSString *url = skin[@"url"];
        NSRange match = [url rangeOfString:@"^https?://textures[.]minecraft[.]net/texture/[0-9a-fA-F]{32,64}$"
                                   options:NSRegularExpressionSearch];
        if (match.location != 0 || match.length != url.length) return nil;
        NSDictionary *metadata = skin[@"metadata"];
        self.skin = [DragonAccountSkin new];
        self.skin.slim = [metadata isKindOfClass:NSDictionary.class] && [metadata[@"model"] isEqual:@"slim"];
        return [NSURL URLWithString:[@"https://textures.minecraft.net/texture/" stringByAppendingString:url.lastPathComponent]];
    }
    return nil;
}

- (UIImage *)readTexture {
    const unsigned char *bytes = self.body.bytes;
    if (self.body.length < 33 || memcmp(bytes,"\211PNG\r\n\032\n\0\0\0\015IHDR\0\0\0\100\0\0\0",23) ||
        (bytes[23] != 32 && bytes[23] != 64)) return nil;
    UIImage *image = [UIImage imageWithData:self.body];
    if (!image.CGImage || image.images.count || CGImageGetWidth(image.CGImage) != 64 ||
        CGImageGetHeight(image.CGImage) != bytes[23]) return nil;
    return image;
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    if (error || !self.body.length) {
        self.skin = nil;
    } else if (!self.skin) {
        NSURL *url = [self readProfile];
        if (url) {
            self.body = nil;
            self.task = [session dataTaskWithURL:url];
            if (self.cancelled) [self.task cancel];
            else [self.task resume];
            return;
        }
    } else {
        self.skin.image = [self readTexture];
        if (!self.skin.image) self.skin = nil;
    }
    self.task = nil;
    [session finishTasksAndInvalidate];
    dispatch_async(dispatch_get_main_queue(), ^{ self.completion(self.skin); });
}
@end
