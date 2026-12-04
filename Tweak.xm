#import <Foundation/Foundation.h>
#import "AdFilter.h"

// Alternate path for JSON decoded directly from network data. The guard
// allows us to inspect unmodified JSON without re-entering the parser hook.
static thread_local BOOL RARRawDecode = NO;

static BOOL RARRedditHost(NSURL *url) {
    NSString *host = url.host.lowercaseString;
    return [host isEqualToString:@"reddit.com"] || [host hasSuffix:@".reddit.com"] ||
           [host isEqualToString:@"redditmedia.com"] || [host hasSuffix:@".redditmedia.com"] ||
           [host isEqualToString:@"redd.it"] || [host hasSuffix:@".redd.it"];
}
static NSData *RARFilterResponse(NSData *data, NSURLResponse *response) {
    if (!data.length || !RARRedditHost(response.URL)) return data;
    NSString *mime = response.MIMEType.lowercaseString;
    if (![mime isEqualToString:@"application/json"] && ![mime hasSuffix:@"+json"]) return data;
    if (![response isKindOfClass:[NSHTTPURLResponse class]]) return data;
    NSInteger status = [(NSHTTPURLResponse *)response statusCode];
    if (status < 200 || status >= 300) return data;
    NSError *error = nil;
    id decoded = nil;
    BOOL previous = RARRawDecode;
    RARRawDecode = YES;
    @try {
        decoded = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
    } @finally {
        RARRawDecode = previous;
    }
    if (!decoded || error) return data;
    id filtered = RARFilterJSON(decoded, 0);
    if (filtered == decoded || ![NSJSONSerialization isValidJSONObject:filtered]) return data;
    NSData *result = [NSJSONSerialization dataWithJSONObject:filtered options:0 error:nil];
    return result ?: data;
}

%hook NSJSONSerialization
+ (id)JSONObjectWithData:(NSData *)data options:(NSJSONReadingOptions)options error:(NSError **)error {
    id result = %orig;
    return RARRawDecode ? result : RARFilterJSON(result, 0);
}
+ (id)JSONObjectWithStream:(NSInputStream *)stream options:(NSJSONReadingOptions)options error:(NSError **)error {
    id result = %orig;
    return RARRawDecode ? result : RARFilterJSON(result, 0);
}
%end

%hook NSURLSession
- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completion {
    if (!completion || !RARRedditHost(request.URL)) return %orig;
    return %orig(request, ^(NSData *data, NSURLResponse *response, NSError *error) {
        completion(error ? data : RARFilterResponse(data, response), response, error);
    });
}
- (NSURLSessionDataTask *)dataTaskWithURL:(NSURL *)url completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completion {
    if (!completion || !RARRedditHost(url)) return %orig;
    return %orig(url, ^(NSData *data, NSURLResponse *response, NSError *error) {
        completion(error ? data : RARFilterResponse(data, response), response, error);
    });
}
%end

%ctor {
    if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.reddit.Reddit"]) {
        %init;
    }
}
