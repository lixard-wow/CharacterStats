local ADDON_NAME, ns = ...
ns.CHANGELOG = {
    {
        version = "3.1.0",
        sections = {
            {
                title = "NEWS_ADDED",
                notes = {
                    { key = "NEWS_310_CHONKY" },
                    { key = "NEWS_310_CHONKY_COLORS" },
                },
            },
            {
                title = "NEWS_CHANGED",
                notes = {
                    { key = "NEWS_310_CHONKY_DEFAULT" },
                    { key = "NEWS_310_HIDDEN" },
                    { key = "NEWS_310_GREEN", only = "forever" },
                },
            },
            {
                title = "NEWS_FIXED",
                notes = {
                    { key = "NEWS_310_LAYOUT" },
                },
            },
        },
    },
    {
        version = "3.0.0",
        sections = {
            {
                title = "NEWS_ADDED",
                notes = {
                    { key = "NEWS_300_PATCH_122", only = "retail" },
                    { key = "NEWS_300_WHATS_NEW" },
                    { key = "NEWS_300_RESET_PROFILE" },
                    { key = "NEWS_300_SAMPLE_SLOT" },
                    { key = "NEWS_300_RESET_POSITION" },
                },
            },
            {
                title = "NEWS_CHANGED",
                notes = {
                    { key = "NEWS_300_OPTIONS" },
                    { key = "NEWS_300_THEME" },
                    { key = "NEWS_300_STRIP" },
                    { key = "NEWS_300_LEDGER" },
                    { key = "NEWS_300_SPEC_COPY" },
                    { key = "NEWS_300_COMMANDS" },
                    { key = "NEWS_300_DUAL_SPEC", only = "forever" },
                },
            },
            {
                title = "NEWS_FIXED",
                notes = {
                    { key = "NEWS_300_BARS", only = "retail" },
                    { key = "NEWS_300_ENCHANTS", only = "forever" },
                    { key = "NEWS_300_ILVL_COLOR", only = "classic" },
                    { key = "NEWS_300_SWITCH" },
                },
            },
        },
    },
    {
        version = "2.2.2",
        sections = {
            {
                title = "NEWS_CHANGED",
                notes = {
                    { key = "NEWS_222_MANA", only = "classic" },
                },
            },
            {
                title = "NEWS_FIXED",
                notes = {
                    { key = "NEWS_222_PATCH_1217", only = "retail" },
                    { key = "NEWS_222_PRIMARY", only = "forever" },
                    { key = "NEWS_222_LEGS", only = "retail" },
                    { key = "NEWS_222_COMBAT" },
                    { key = "NEWS_222_MASTERY", only = "retail" },
                    { key = "NEWS_222_SHARE" },
                },
            },
        },
    },
}
