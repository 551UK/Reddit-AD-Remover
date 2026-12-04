#import <Foundation/Foundation.h>
#import "../AdFilter.h"

static void Check(BOOL condition, NSString *message) {
    if (!condition) { NSLog(@"FAIL: %@", message); exit(1); }
}
int main(void) {
    @autoreleasepool {
        NSDictionary *organic = @{@"__typename":@"SubredditPost", @"id":@"normal", @"title":@"Ad review", @"adPayload":NSNull.null};
        NSDictionary *ad = @{@"__typename":@"AdPost", @"id":@"sponsored"};
        NSDictionary *group = @{@"groupId":@"a", @"adPayload":@{@"impressionId":@"x"}, @"cells":@[@{@"__typename":@"TextCell"}]};
        NSDictionary *search = @{@"__typename":@"SearchAdPost", @"post":ad};
        NSDictionary *comment = @{@"__typename":@"ConversationAdFeedUnit"};
        NSDictionary *placeholder = @{@"__typename":@"ConversationAdPlaceholderFeedUnit"};
        NSDictionary *video = @{@"isAdPost":@YES};
        NSDictionary *edge = @{@"node":ad, @"cursor":@"ad-edge"};
        NSDictionary *normalEdge = @{@"node":organic, @"cursor":@"keep"};
        NSDictionary *legacy = @{@"kind":@"t3", @"data":@{@"promoted":@YES}};
        NSDictionary *normalGroup = @{@"groupId":@"normal", @"adPayload":NSNull.null, @"cells":@[@{@"__typename":@"TextCell"}]};
        NSDictionary *adCells = @{@"groupId":@"cells", @"cells":@[@{@"__typename":@"AdMetadataCell"}, @{@"__typename":@"AdGalleryCell"}]};
        NSArray *mixed = @[organic,ad,group,search,comment,placeholder,video,edge,normalEdge,legacy,normalGroup,adCells];
        NSDictionary *input = @{@"data":@{@"feed":@{@"items":mixed,@"pageInfo":@{@"endCursor":@"next"}}}};
        NSDictionary *out = RARFilterJSON(input,0);
        Check([out[@"data"][@"feed"][@"items"] isEqual:@[organic, normalEdge, normalGroup]], @"all recognised fixtures removed");
        Check([out[@"data"][@"feed"][@"pageInfo"][@"endCursor"] isEqual:@"next"], @"cursor preserved");
        Check(RARFilterJSON(organic,0) == organic, @"unchanged object preserved");
        Check(RARFilterJSON(out,0) == out, @"idempotent");
        Check(RARFilterJSON(ad,0) == ad, @"singular object preserved");
        NSMutableArray *mutable = [mixed mutableCopy];
        Check([RARFilterJSON(mutable,0) isKindOfClass:NSMutableArray.class], @"mutability preserved");
        Check([RARFilterJSON(@[NSNull.null,@"promoted",@42],0) count] == 3, @"scalars preserved");
        NSLog(@"All ad-filter fixture checks passed");
    }
    return 0;
}
