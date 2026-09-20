[CCode (cheader_filename = "sys/acl.h")]
namespace PosixAcl {
    [CCode (cname = "acl_type_t", cprefix = "ACL_TYPE_")]
    public enum Type {
        ACCESS,
        DEFAULT
    }

    [CCode (
        cname = "int",
        cprefix = "ACL_",
        has_type_id = false
    )]
    public enum EntryId {
        FIRST_ENTRY,
        NEXT_ENTRY
    }

    [CCode (
        cname = "acl_tag_t",
        cprefix = "ACL_",
        has_type_id = false
    )]
    public enum Tag {
        UNDEFINED_TAG,
        USER_OBJ,
        USER,
        GROUP_OBJ,
        GROUP,
        MASK,
        OTHER
    }

    // acl_to_text() returns memory that must be released with acl_free().
    [Compact]
    [CCode (
        cname = "char",
        free_function = "acl_free",
        has_type_id = false
    )]
    public class Text {
    }

    // Entries are borrowed from their parent ACL and are not freed separately.
    [Compact]
    [CCode (
        cname = "struct __acl_entry_ext",
        has_type_id = false
    )]
    public class Entry {
        [CCode (cname = "acl_get_tag_type")]
        public int get_tag_type (out Tag tag);

        [CCode (cname = "acl_set_tag_type")]
        public int set_tag_type (Tag tag);
    }

    [Compact]
    [CCode (
        cname = "struct __acl_ext",
        free_function = "acl_free",
        has_type_id = false
    )]
    public class Acl {
        [CCode (cname = "acl_get_file")]
        public static Acl? get_file (string path, Type type);

        [CCode (cname = "acl_from_text")]
        public static Acl? from_text (string text);

        [CCode (cname = "acl_dup")]
        public Acl? duplicate ();

        [CCode (cname = "acl_valid")]
        public int valid ();

        [CCode (cname = "acl_to_text")]
        public Text? to_text (out ssize_t length);

        [CCode (cname = "acl_get_entry")]
        public int get_entry (
            EntryId entry_id,
            out unowned Entry? entry
        );
    }
}