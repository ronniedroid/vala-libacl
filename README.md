# vala-libacl
libacl bindings for vala

## Usage

Requires libacl's development files (`libacl-devel` / `libacl1-dev`). Copy
`libacl.vapi` into your project (or install it with `meson install`) and build with `--pkg=libacl` and the `libacl` pkg-config
dependency.

```vala
var acl = Acl.List.get_file ("/some/file", Acl.Type.ACCESS);
print ("%s", acl.to_text ().to_string ());

unowned Acl.Entry entry;
Acl.List.create_entry (ref acl, out entry);
entry.set_tag_type (Acl.Tag.USER);
entry.set_qualifier (1000);
Acl.List.calc_mask (ref acl);
acl.set_file ("/some/file", Acl.Type.ACCESS);
```

Notes:

- Nothing needs to be freed by hand. `List`, `Text` and `Qualifier` are released
  with `acl_free()` automatically; `Entry` and `Permset` are borrowed from
  their parent `List`.
- Text returned by libacl is an `Acl.Text`, not a `string`, because it
  must be freed with `acl_free()`. Call `.to_string ()` or use it in a string
  template (`@"$(acl.to_text ())"`). Likewise `Entry.get_qualifier ()`
  returns a `Qualifier`; read the id with `.value`.
- `create_entry()` and `calc_mask()` may reallocate the ACL, so they are
  static and take it by `ref`.
- With `using Acl;`, write `Acl.List` and `Acl.Type` in full, since GLib has
  `List` and `Type` too.
- The binding needs only GLib (no `posix.vapi`). Its `Id` and `Mode` types
  convert implicitly to and from integers and `Posix.uid_t`/`gid_t`/`mode_t`.

## Tests

```sh
meson setup build && meson test -C build
```
