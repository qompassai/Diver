; extends

; Embedded WGSL: template literals tagged with a /* wgsl */ comment —
; the estate WebGPU kit's authoring convention (kit/shaders.js,
; kit/runtime.js). The capture is the template's (string_fragment)
; children, so the ${...} interpolations are excluded by
; construction and only the static spans reach the wgsl parser.
; A fragment that ends at a substitution seam parses with errors
; at the seam — expected; correctness is the kit selfcheck's
; naga leg, not this query. Highlighting only.
(
  (comment) @_wgsl_tag
  (template_string
    (string_fragment) @injection.content)
  (#eq? @_wgsl_tag "/* wgsl */")
  (#set! injection.language "wgsl")
)
