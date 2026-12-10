pragma Singleton

import qs.Commons as Commons

// The upstream weather model and provider errors use English source text.
// Using the same keys here gives unrecognized messages a readable fallback.
Commons.Translations {
  directory: Qt.resolvedUrl(".")
}
