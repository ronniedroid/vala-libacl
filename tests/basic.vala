using Acl;

const string MINIMAL = "user::rw-\ngroup::r--\nother::r--\n";

void test_parse_and_iterate () {
    var acl = Acl.List.from_text (MINIMAL);
    assert (acl != null);
    assert (acl.valid () == 0);
    assert (acl.entries () == 3);

    Tag[] expected = { Tag.USER_OBJ, Tag.GROUP_OBJ, Tag.OTHER };
    int i = 0;

    unowned Entry? entry;
    int result = acl.get_entry (EntryId.FIRST_ENTRY, out entry);
    while (result == 1) {
        Tag tag;
        assert (entry.get_tag_type (out tag) == 0);
        assert (tag == expected[i++]);
        result = acl.get_entry (EntryId.NEXT_ENTRY, out entry);
    }
    assert (result == 0);
    assert (i == 3);
}

void test_text () {
    var acl = Acl.List.from_text (MINIMAL);

    ssize_t len;
    var text = acl.to_text (out len);
    assert (text != null);
    assert (text.to_string () == MINIMAL);
    assert (len == MINIMAL.length);

    // The length is optional, and Text works in string templates.
    assert (@"$(acl.to_text ())" == MINIMAL);

    assert (acl.to_any_text (null, ',', TextOptions.ABBREVIATE).to_string () ==
            "u::rw-,g::r--,o::r--");
    assert (acl.to_any_text ("# ").to_string () ==
            "# user::rw-\n# group::r--\n# other::r--");
}

void test_mode () {
    var acl = Acl.List.from_mode (0640);
    assert (acl != null);
    assert (acl.to_any_text (null, ',').to_string () ==
            "user::rw-,group::r--,other::---");

    Posix.mode_t mode;
    assert (acl.equiv_mode (out mode) == 0);
    assert (mode == 0640);
    assert (acl.equiv_mode () == 0);

    var other = Acl.List.from_text (MINIMAL);
    assert (acl.compare (other) == 1);
    assert (acl.compare (acl.duplicate ()) == 0);
}

void test_build () {
    var acl = Acl.List.init (4);
    assert (acl != null);

    Tag[] tags = { Tag.USER_OBJ, Tag.GROUP_OBJ, Tag.OTHER };
    Perm[] perms = { Perm.READ | Perm.WRITE, Perm.READ, 0 };
    for (int i = 0; i < tags.length; i++) {
        unowned Entry entry;
        assert (Acl.List.create_entry (ref acl, out entry) == 0);
        assert (entry.set_tag_type (tags[i]) == 0);

        unowned Permset permset;
        assert (entry.get_permset (out permset) == 0);
        assert (permset.clear_perms () == 0);
        if (perms[i] != 0)
            assert (permset.add_perm (perms[i]) == 0);
    }

    // Named user entry with a qualifier.
    unowned Entry user;
    assert (Acl.List.create_entry (ref acl, out user) == 0);
    assert (user.set_tag_type (Tag.USER) == 0);
    assert (user.set_qualifier (1234) == 0);

    unowned Permset ps;
    user.get_permset (out ps);
    ps.add_perm (Perm.READ | Perm.EXECUTE);
    assert (ps.get_perm (Perm.EXECUTE) == 1);
    assert (ps.get_perm (Perm.WRITE) == 0);
    ps.delete_perm (Perm.EXECUTE);
    assert (ps.get_perm (Perm.EXECUTE) == 0);

    // The qualifier is freed automatically and converts to uid_t.
    var q = user.get_qualifier ();
    assert (q != null);
    Posix.uid_t uid = q.value;
    assert (uid == 1234);

    // Temporaries are freed with acl_free() too.
    assert ((uint) user.get_qualifier ().value == 1234);
    assert (@"$((uint) user.get_qualifier ().value)" == "1234");

    // Entries without a qualifier return null.
    unowned Entry? first;
    acl.get_entry (EntryId.FIRST_ENTRY, out first);
    assert (first.get_qualifier () == null);

    // Missing mask: invalid until calc_mask().
    int last;
    int r = acl.check (out last);
    assert (r == CheckError.MISS_ERROR);
    assert (((CheckError) r).to_string () != null);
    assert (acl.valid () == -1);

    assert (Acl.List.calc_mask (ref acl) == 0);
    assert (acl.valid () == 0);
    assert (acl.check () == 0);
    assert (acl.entries () == 5);

    var text = acl.to_any_text (null, ',', TextOptions.ABBREVIATE | TextOptions.NUMERIC_IDS);
    assert (text.to_string () == "u::rw-,u:1234:r--,g::r--,m::r--,o::---");

    assert (acl.equiv_mode () == 1);

    assert (acl.delete_entry (user) == 0);
    assert (acl.entries () == 4);
}

void test_copy_entry () {
    var src = Acl.List.from_text ("user::rwx,user:42:rw-,group::r-x,mask::rwx,other::r--");
    var dst = Acl.List.init ();

    unowned Entry? from;
    int r = src.get_entry (EntryId.FIRST_ENTRY, out from);
    while (r == 1) {
        unowned Entry to;
        assert (Acl.List.create_entry (ref dst, out to) == 0);
        assert (to.copy_from (from) == 0);
        r = src.get_entry (EntryId.NEXT_ENTRY, out from);
    }
    assert (src.compare (dst) == 0);

    // set_permset() copies permissions between entries.
    unowned Entry other;
    unowned Permset ps;
    dst.get_entry (EntryId.FIRST_ENTRY, out from);
    from.get_permset (out ps);
    Acl.List.create_entry (ref dst, out other);
    other.set_tag_type (Tag.GROUP);
    other.set_qualifier ((Posix.gid_t) 7);
    assert (other.set_permset (ps) == 0);
    assert ("group:7:rwx" in dst.to_any_text (null, ',', TextOptions.NUMERIC_IDS).to_string ());
}

void test_external () {
    var acl = Acl.List.from_text ("user::rwx,user:42:r--,group::r-x,mask::r-x,other::---");
    ssize_t size = acl.size ();
    assert (size > 0);

    var buf = new uint8[size];
    assert (acl.copy_ext (buf) == 0);

    var small = new uint8[1];
    assert (acl.copy_ext (small) == -1);
    assert (Posix.errno == Posix.ERANGE);

    var copy = Acl.List.copy_int (buf);
    assert (copy != null);
    assert (acl.compare (copy) == 0);
}

void test_file () {
    string path;
    int fd;
    try {
        fd = FileUtils.open_tmp ("vala-libacl-XXXXXX", out path);
    } catch (FileError e) {
        GLib.error ("%s", e.message);
    }
    FileUtils.chmod (path, 0640);

    var acl = Acl.List.get_file (path, Acl.Type.ACCESS);
    assert (acl != null);
    Posix.mode_t mode;
    assert (acl.equiv_mode (out mode) == 0);
    assert (mode == 0640);

    assert (Acl.List.get_fd (fd) != null);
    assert (Acl.List.get_file_at (Posix.AT_FDCWD, path, 0, Acl.Type.ACCESS) != null);
    assert (extended_file (path) == 0);
    assert (extended_fd (fd) == 0);
    assert (extended_file_at (Posix.AT_FDCWD, path, 0) == 0);

    // A mode-equivalent ACL works even without filesystem ACL support.
    assert (Acl.List.from_mode (0600).set_file (path, Acl.Type.ACCESS) == 0);
    assert (Acl.List.from_mode (0604).set_fd (fd) == 0);
    Acl.List.get_file (path, Acl.Type.ACCESS).equiv_mode (out mode);
    assert (mode == 0604);

    // Extended ACLs need filesystem support; skip that part without it.
    var ext = Acl.List.from_text ("u::rw-,u:%u:r--,g::---,m::r--,o::---".printf ((uint) Posix.getuid ()));
    if (ext.set_file (path, Acl.Type.ACCESS) == 0) {
        assert (extended_file (path) == 1);
        assert (extended_file_nofollow (path) == 1);
        assert (Acl.List.get_file (path, Acl.Type.ACCESS).compare (ext) == 0);
    } else {
        message ("extended ACLs unsupported on %s, skipped", path);
    }

    Posix.close (fd);
    FileUtils.unlink (path);
}

void test_errors () {
    assert (Acl.List.from_text ("not an acl") == null);
    assert (Acl.List.get_file ("/nonexistent/vala-libacl", Acl.Type.ACCESS) == null);
    assert (Posix.errno == Posix.ENOENT);
}

int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/acl/parse", test_parse_and_iterate);
    Test.add_func ("/acl/text", test_text);
    Test.add_func ("/acl/mode", test_mode);
    Test.add_func ("/acl/build", test_build);
    Test.add_func ("/acl/copy-entry", test_copy_entry);
    Test.add_func ("/acl/external", test_external);
    Test.add_func ("/acl/file", test_file);
    Test.add_func ("/acl/errors", test_errors);
    return Test.run ();
}
