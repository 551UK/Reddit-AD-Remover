#import <Foundation/Foundation.h>

// Exact model names from Reddit 2026.46.0; no matching on user text, URLs,
// advertiser usernames, or arbitrary strings containing "ad".
static BOOL RARFlag(id value) {
    return [value isKindOfClass:[NSNumber class]] && [value isEqual:@YES];
}
static BOOL RARPresent(id value) {
    return value != nil && value != [NSNull null];
}
static BOOL RARAdType(id type) {
    if (![type isKindOfClass:[NSString class]]) return NO;
    static NSSet *types;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        types = [NSSet setWithArray:@[
            @"AdPost", @"SearchAdPost", @"ConversationAdFeedUnit",
            @"ConversationAdPlaceholderFeedUnit", @"HiddenAdPostReplacementFeedElement",
            @"AdBrandLiftStudyCell", @"AdBrandSurveyCell", @"AdFreeFormCell",
            @"AdGalleryCell", @"AdLlmPostSuggestionsCell", @"AdMetadataCell",
            @"AdPromotedCommunityPostCell", @"AdPromotedUserPostCollectionCell",
            @"AdSpotlightVideoCell", @"AdSupplementaryTextCell"
        ]];
    });
    return [types containsObject:type];
}
static BOOL RARIsAdRecord(id value, NSUInteger depth) {
    if (depth > 8 || ![value isKindOfClass:[NSDictionary class]]) return NO;
    NSDictionary *d = value;
    if (RARAdType(d[@"__typename"])) return YES;
    if (RARFlag(d[@"isAdPost"]) || RARFlag(d[@"isAd"]) ||
        RARFlag(d[@"isPromoted"]) || RARFlag(d[@"promoted"])) return YES;

    // FeedKit CellGroupFragment has an optional adPayload and optional cells.
    // Restrict this marker to cell-group-shaped records, not other dictionaries.
    if ((RARPresent(d[@"groupId"]) || [d[@"cells"] isKindOfClass:[NSArray class]]) &&
        [d[@"adPayload"] isKindOfClass:[NSDictionary class]] &&
        [(NSDictionary *)d[@"adPayload"] count] > 0) return YES;

    // An ad metadata cell identifies the whole sponsored card, rather than
    // deleting each visual slice independently.
    NSArray *cells = [d[@"cells"] isKindOfClass:[NSArray class]] ? d[@"cells"] : nil;
    if (cells.count) {
        BOOL allAds = YES;
        for (id cell in cells) {
            if (!RARIsAdRecord(cell, depth + 1)) allAds = NO;
        }
        if (allAds) return YES;
    }
    // GraphQL connections and feed/search/post wrappers.
    for (NSString *key in @[@"node", @"cellGroup", @"cell", @"post", @"adPost", @"ad", @"feedUnit", @"element"]) {
        if (RARIsAdRecord(d[key], depth + 1)) return YES;
    }
    // Legacy Reddit listing records have a kind and a nested data dictionary.
    if ([d[@"kind"] isEqual:@"t3"] && RARIsAdRecord(d[@"data"], depth + 1)) return YES;
    return NO;
}

// Remove whole entries only from arrays. Preserve dictionary schema, nulls,
// pagination metadata, order, and the original object when nothing changes.
static id RARFilterJSON(id value, NSUInteger depth) {
    if (depth > 96) return value;
    if ([value isKindOfClass:[NSArray class]]) {
        NSArray *source = value;
        NSMutableArray *out = nil;
        for (NSUInteger i = 0; i < source.count; i++) {
            id item = source[i];
            if (RARIsAdRecord(item, 0)) {
                if (!out) out = [[source subarrayWithRange:NSMakeRange(0, i)] mutableCopy];
                continue;
            }
            id filtered = RARFilterJSON(item, depth + 1);
            if (!out && filtered != item) out = [[source subarrayWithRange:NSMakeRange(0, i)] mutableCopy];
            if (out) [out addObject:filtered];
        }
        if (!out) return value;
        return [source isKindOfClass:[NSMutableArray class]] ? out : [out copy];
    }
    if ([value isKindOfClass:[NSDictionary class]]) {
        NSDictionary *source = value;
        NSMutableDictionary *out = nil;
        for (id key in source) {
            id item = source[key];
            id filtered = RARFilterJSON(item, depth + 1);
            if (filtered != item) {
                if (!out) out = [source mutableCopy];
                out[key] = filtered;
            }
        }
        if (!out) return value;
        return [source isKindOfClass:[NSMutableDictionary class]] ? out : [out copy];
    }
    return value;
}
