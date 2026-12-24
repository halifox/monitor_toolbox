enum ScreenTestPattern {
  black,
  white,
  red,
  green,
  blue,
  grayscale,
  gradient,
  checkerboard,
  pixelGrid,
  nearBlack,
  nearWhite,
  text,
  motion,
}

class ScreenTestDefinition {
  const ScreenTestDefinition({
    required this.pattern,
    required this.label,
    this.description = '',
    this.requiresFullscreen = false,
  });

  final ScreenTestPattern pattern;
  final String label;
  final String description;
  final bool requiresFullscreen;
}

const screenTests = <ScreenTestDefinition>[
  ScreenTestDefinition(pattern: ScreenTestPattern.black, label: 'Black'),
  ScreenTestDefinition(pattern: ScreenTestPattern.white, label: 'White'),
  ScreenTestDefinition(pattern: ScreenTestPattern.red, label: 'Red'),
  ScreenTestDefinition(pattern: ScreenTestPattern.green, label: 'Green'),
  ScreenTestDefinition(pattern: ScreenTestPattern.blue, label: 'Blue'),
  ScreenTestDefinition(
    pattern: ScreenTestPattern.grayscale,
    label: 'Grayscale',
  ),
  ScreenTestDefinition(pattern: ScreenTestPattern.gradient, label: 'Gradient'),
  ScreenTestDefinition(
    pattern: ScreenTestPattern.checkerboard,
    label: 'Checkerboard',
  ),
  ScreenTestDefinition(
    pattern: ScreenTestPattern.pixelGrid,
    label: 'Pixel grid',
  ),
  ScreenTestDefinition(
    pattern: ScreenTestPattern.nearBlack,
    label: 'Near black',
  ),
  ScreenTestDefinition(
    pattern: ScreenTestPattern.nearWhite,
    label: 'Near white',
  ),
  ScreenTestDefinition(pattern: ScreenTestPattern.text, label: 'Text clarity'),
  ScreenTestDefinition(pattern: ScreenTestPattern.motion, label: 'Motion'),
];
