/// Draws a safe-ui-blocks view: a title and a short list of blocks, sent as
/// JSON by a language model or a server, and checked before anything is drawn.
library;

export 'src/blocks_view.dart' show BlocksView, BlockImageBuilder;
export 'src/format.dart' show formatPrice, minorUnitDigits;
export 'src/theme.dart' show BlocksTheme;
export 'src/validate.dart'
    show
        blockTypes,
        headingsShown,
        isSafeUrl,
        isUnsafeText,
        validateView,
        viewMaxBlocks,
        viewMaxChars;
