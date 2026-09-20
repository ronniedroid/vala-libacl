void main () {
    var acl = PosixAcl.Acl.from_text (
        "user::rw-\ngroup::r--\nother::r--\n"
    );

    if (acl == null) {
        stderr.printf ("Failed to parse ACL\n");
        return;
    }

    unowned PosixAcl.Entry? entry;

    int result = acl.get_entry (
        PosixAcl.EntryId.FIRST_ENTRY,
        out entry
    );

    while (result == 1) {
        PosixAcl.Tag tag;

        if (entry.get_tag_type (out tag) != 0) {
            stderr.printf ("Failed to get entry tag\n");
            return;
        }

        print ("Tag: %d\n", tag);

        result = acl.get_entry (
            PosixAcl.EntryId.NEXT_ENTRY,
            out entry
        );
    }

    if (result == -1)
        stderr.printf ("Failed while reading ACL entries\n");
}