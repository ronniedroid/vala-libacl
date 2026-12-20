project(
  'vala-libacl',
  ['vala', 'c'],
  version: '0.1.0',
  meson_version: '>= 1.0.0',
)

libacl_dep = dependency('libacl')
glib_dep = dependency('glib-2.0')

install_data(
  'libacl.vapi',
  install_dir: get_option('datadir') / 'vala' / 'vapi',
)

test_exe = executable(
  'basic',
  'tests/basic.vala',
  dependencies: [glib_dep, libacl_dep],
  vala_args: [
    '--vapidir=' + meson.current_source_dir(),
    '--pkg=libacl',
    '--pkg=posix',
  ],
)

test('basic', test_exe)
