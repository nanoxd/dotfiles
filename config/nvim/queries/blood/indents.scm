; Indentation for nvim-treesitter.
[
  (block)
  (brace_list)
  (construct_expr)
  (parameters)
  (type_parameters)
  (type_arguments)
  (list_expr)
  (map_literal)
  (match_expr)
  (struct_item)
  (enum_item)
  (trait_item)
  (impl_item)
  (service_item)
] @indent.begin

[
  "}"
  "]"
  ")"
] @indent.branch @indent.end

; Items sit at the top level even when an attribute such as `@derive` starts them.
(struct_item
  [
    (attribute _ @indent.zero)
    (visibility _ @indent.zero)
    "struct" @indent.zero
  ])

(enum_item
  [
    (attribute _ @indent.zero)
    (visibility _ @indent.zero)
    "enum" @indent.zero
  ])
