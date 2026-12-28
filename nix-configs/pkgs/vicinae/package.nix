{ basePackage }:
basePackage.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [ ./respect-index-exclusions.patch ];
})
