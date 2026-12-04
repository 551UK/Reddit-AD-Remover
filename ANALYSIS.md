# Reddit 2026.46.0 static inspection

Target: com.reddit.Reddit, minimum OS 16.0. Evidence comes from the supplied decrypted IPA's main Mach-O strings and symbols. The original IPA is not included.

| Surface | Evidence |
| --- | --- |
| Feed cards | FeedKit_Apollo.CellGroupFragment.adPayload, .cells, .groupId; AdCellGroupConverterImpl; AdFilteringFeedElementTransformer; AdHidingFeedElementTransformer |
| Feed formats | AdMetadataCell, AdFreeFormCell, AdGalleryCell, AdBrandLiftStudyCell, AdBrandSurveyCell, AdPromotedCommunityPostCell, AdPromotedUserPostCollectionCell, AdSpotlightVideoCell, AdLlmPostSuggestionsCell, AdSupplementaryTextCell |
| Comments | ConversationAdFeedUnit, ConversationAdPlaceholderFeedUnit, PdpCommentsAdsQuery, PDPFeedAdsFactoryImpl, ConversationAdElementTransformer |
| Search | SearchAdPost, SearchAdPostComponentBuilder, SearchAdSliceView, includeSearchAds |
| Video | LegacyVideoCellFragment.isAdPost, AdPost, RedditAds_HybridVideoPage_Impl.AdPostDetailViewController |
| Parsing | NSJSONSerialization import and JSONObjectWithData:options:error: selector |

Implementation uses exact ad markers and removes array records before model creation where the hooked decoding paths are used. It does not set Premium state, alter accounts, block domains, hide UIViews, or hook unverified Swift ABI signatures.

Limitations: static evidence is not a live call trace. Locally inserted placeholders, Swift-only decoders, cached models, delegate-based network streams and new ad types can bypass these entry points. The named Swift transformers are identified, not directly hooked. All surfaces require on-device verification. Tests are synthetic and do not establish coverage against live responses.
