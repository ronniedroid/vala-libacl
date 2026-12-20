/* libacl.vapi
 *
 * Vala bindings for libacl: POSIX 1003.1e draft 17 access control lists
 * (sys/acl.h) and the Linux extensions declared in acl/libacl.h.
 *
 * Memory management is automatic; nothing returned by these bindings needs
 * to be freed by hand.
 *
 *  - List, Text and Qualifier values are owned and released with acl_free() when
 *    they go out of scope. libacl prefixes these allocations with a hidden
 *    header, so they must never be released with free() or g_free(); that
 *    is why Text is not a plain string (see Text below).
 *  - Entry and Permset are descriptors into their parent List. They are
 *    always unowned and become invalid when that List is freed or, for an
 *    Entry, when the entry is deleted.
 *
 * Functions keep libacl's return conventions: 0 on success, -1 on failure
 * with errno set (GLib.errno, GLib.strerror()), unless documented
 * otherwise.
 */
[CCode (cheader_filename = "sys/acl.h,acl/libacl.h", lower_case_cprefix = "acl_")]
namespace Acl {
    /* ------------------------------------------------------------------ */
    /* Types                                                              */
    /* ------------------------------------------------------------------ */

    /* A user or group id (id_t). Converts implicitly from integers,
     * Posix.uid_t and Posix.gid_t, and back to Posix.uid_t and gid_t. */
    [SimpleType]
    [IntegerType (rank = 9)]
    [CCode (cname = "id_t", cheader_filename = "sys/types.h", has_type_id = false)]
    public struct Id {
    }

    /* The qualifier returned by Entry.get_qualifier(): a libacl-allocated
     * id_t, freed automatically with acl_free(). Read it with .value:
     *
     *     uint uid = (uint) entry.get_qualifier ().value;
     *
     * This is a compact class rather than a nullable Id? because valac
     * (0.56) frees temporary Id? values with g_free() and ignores the
     * struct's free_function, which would crash on libacl memory. */
    [Compact]
    [CCode (cname = "id_t", free_function = "acl_free", has_type_id = false)]
    public class Qualifier {
        /* Compiles to a dereference of the id_t pointer. */
        public Id value { [CCode (cname = "*")] get; }
    }

    /* File permission bits (mode_t). Converts implicitly from integer
     * literals such as 0640 and to and from Posix.mode_t. */
    [SimpleType]
    [IntegerType (rank = 9)]
    [CCode (cname = "mode_t", cheader_filename = "sys/types.h", has_type_id = false)]
    public struct Mode {
    }

    /* The qualifier of an entry that has none. */
    [CCode (cname = "ACL_UNDEFINED_ID")]
    public const Id UNDEFINED_ID;

    /* Which of a file's ACLs to read or write. */
    [CCode (cname = "acl_type_t", cprefix = "ACL_TYPE_", has_type_id = false)]
    public enum Type {
        ACCESS,
        DEFAULT
    }

    [CCode (cname = "int", cprefix = "ACL_", has_type_id = false)]
    public enum EntryId {
        FIRST_ENTRY,
        NEXT_ENTRY
    }

    [CCode (cname = "acl_tag_t", cprefix = "ACL_", has_type_id = false)]
    public enum Tag {
        UNDEFINED_TAG,
        USER_OBJ,
        USER,
        GROUP_OBJ,
        GROUP,
        MASK,
        OTHER
    }

    /* Permission bits. libacl accepts combinations, e.g. READ | WRITE. */
    [Flags]
    [CCode (cname = "acl_perm_t", cprefix = "ACL_", has_type_id = false)]
    public enum Perm {
        READ,
        WRITE,
        EXECUTE
    }

    /* Options for List.to_any_text(). */
    [Flags]
    [CCode (cname = "int", cprefix = "TEXT_", has_type_id = false)]
    public enum TextOptions {
        /* Add "#effective:" comments where effective rights differ. */
        SOME_EFFECTIVE,
        /* Add "#effective:" comments to every entry affected by the mask. */
        ALL_EFFECTIVE,
        /* Align effective rights comments using tabs. */
        SMART_INDENT,
        /* Print numeric user and group ids instead of names. */
        NUMERIC_IDS,
        /* Abbreviate tag names ("u::rwx" instead of "user::rwx"). */
        ABBREVIATE
    }

    /* Positive results of List.check(). */
    [CCode (cname = "int", cprefix = "ACL_", has_type_id = false)]
    public enum CheckError {
        /* Multiple entries of a type that must be unique. */
        MULTI_ERROR,
        /* Duplicate qualifier among USER or GROUP entries. */
        DUPLICATE_ERROR,
        /* A required entry is missing. */
        MISS_ERROR,
        /* An entry has an invalid tag type. */
        ENTRY_ERROR;

        /* A static description of the error, or null if unknown. */
        [CCode (cname = "acl_error")]
        public unowned string? to_string ();
    }

    /* ------------------------------------------------------------------ */
    /* Functions                                                          */
    /* ------------------------------------------------------------------ */

    /* Removes the default ACL of a directory. */
    public int delete_def_file (string path);

    public int delete_def_file_at (int dirfd, string path, int at_flags);

    /* Returns 1 if the file has an extended or default ACL, 0 if it only
     * has the minimal ACL equivalent to its permission bits, -1 on error. */
    public int extended_file (string path);

    /* Like extended_file() but does not follow symbolic links. */
    public int extended_file_nofollow (string path);

    public int extended_file_at (int dirfd, string path, int at_flags);

    public int extended_fd (int fd);

    /* Copies permission bits and ACLs from one file to another.
     * ctx is a struct error_context* (attr/error_context.h) or null. */
    [CCode (cname = "perm_copy_file")]
    public int perm_copy_file (string src_path, string dst_path, void* ctx = null);

    [CCode (cname = "perm_copy_fd")]
    public int perm_copy_fd (string src_path, int src_fd, string dst_path, int dst_fd, void* ctx = null);

    /* ------------------------------------------------------------------ */
    /* Text                                                               */
    /* ------------------------------------------------------------------ */

    /* A string allocated by libacl, freed automatically with acl_free().
     *
     * It is deliberately not a subclass of string: Vala would then let
     * `string s = acl.to_text ()` take ownership of the buffer and later
     * release it with g_free(), which corrupts memory. Use to_string(), or
     * a string template such as @"$(acl.to_text ())", to get a string. */
    [Compact]
    [CCode (cname = "char", free_function = "acl_free", has_type_id = false)]
    public class Text {
        /* Returns a copy of the text as a string. */
        [CCode (cname = "g_strdup")]
        public string to_string ();
    }

    /* ------------------------------------------------------------------ */
    /* Permset                                                            */
    /* ------------------------------------------------------------------ */

    /* The permission set of an entry, borrowed from its parent List. */
    [Compact]
    [CCode (cname = "struct __acl_permset_ext", lower_case_cprefix = "acl_", has_type_id = false)]
    public class Permset {
        public int add_perm (Perm perm);

        public int delete_perm (Perm perm);

        public int clear_perms ();

        /* Returns 1 if perm is set, 0 if not, -1 on error. */
        public int get_perm (Perm perm);
    }

    /* ------------------------------------------------------------------ */
    /* Entry                                                              */
    /* ------------------------------------------------------------------ */

    /* An ACL entry, borrowed from its parent List. */
    [Compact]
    [CCode (cname = "struct __acl_entry_ext", lower_case_cprefix = "acl_", has_type_id = false)]
    public class Entry {
        public int get_tag_type (out Tag tag);

        public int set_tag_type (Tag tag);

        /* The returned permission set is borrowed from this entry. Changes
         * to it take effect directly; set_permset() is only needed to copy
         * permissions from another entry. */
        public int get_permset (out unowned Permset permset);

        public int set_permset (Permset permset);

        /* For USER and GROUP entries, returns the uid or gid; null on
         * error (errno is EINVAL for other entry types). */
        public Qualifier? get_qualifier ();

        /* Sets the uid or gid of a USER or GROUP entry. */
        public int set_qualifier (Id? id);

        /* Copies tag, qualifier and permissions from source into this entry. */
        [CCode (cname = "acl_copy_entry")]
        public int copy_from (Entry source);
    }

    /* ------------------------------------------------------------------ */
    /* List                                                               */
    /* ------------------------------------------------------------------ */

    /* An access control list (acl_t). Factory functions return null on
     * failure. With `using Acl;` write Acl.List in full: GLib.List exists. */
    [Compact]
    [CCode (cname = "struct __acl_ext", lower_case_cprefix = "acl_", free_function = "acl_free", has_type_id = false)]
    public class List {
        /* Creation ------------------------------------------------------ */

        /* Creates an empty ACL with room for count entries. */
        public static List? init (int count = 0);

        [CCode (cname = "acl_dup")]
        public List? duplicate ();

        public static List? from_text (string text);

        /* Creates a minimal ACL equivalent to the given permission bits. */
        public static List? from_mode (Mode mode);

        /* Files and descriptors ----------------------------------------- */

        public static List? get_file (string path, Type type);

        public static List? get_file_at (int dirfd, string path, int at_flags, Type type);

        public static List? get_fd (int fd);

        [CCode (instance_pos = -1)]
        public int set_file (string path, Type type);

        [CCode (instance_pos = -1)]
        public int set_file_at (int dirfd, string path, int at_flags, Type type);

        [CCode (instance_pos = -1)]
        public int set_fd (int fd);

        /* Entries ------------------------------------------------------- */

        /* Returns 1 if an entry was found, 0 when there are no more
         * entries, -1 on error. */
        public int get_entry (EntryId entry_id, out unowned Entry? entry);

        /* Adds a new entry. libacl may reallocate the ACL, so it is passed
         * by reference:
         *
         *     Acl.List.create_entry (ref acl, out entry);
         */
        public static int create_entry (ref List acl, out unowned Entry entry);

        public int delete_entry (Entry entry);

        /* Returns the number of entries, or -1 on error. */
        public int entries ();

        /* Recalculates the MASK entry, creating it if needed. Passed by
         * reference like create_entry(). */
        public static int calc_mask (ref List acl);

        /* Validation and comparison ------------------------------------- */

        public int valid ();

        /* Returns 0 if valid, a CheckError value if not, -1 on error.
         * last receives the index of the offending entry. */
        public int check (out int last = null);

        /* Returns 0 if equal, 1 if different, -1 on error. */
        [CCode (cname = "acl_cmp")]
        public int compare (List other);

        /* Returns 0 if the ACL can be expressed as permission bits alone
         * (and stores them in mode), 1 if not, -1 on error. */
        public int equiv_mode (out Mode mode = null);

        /* Text ---------------------------------------------------------- */

        public Text? to_text (out ssize_t length = null);

        /* prefix is prepended to every entry and separator goes between
         * entries, e.g. to_any_text (null, ',', TextOptions.ABBREVIATE). */
        public Text? to_any_text (string? prefix = null, char separator = '\n', TextOptions options = 0);

        /* External (binary) representation ------------------------------ */

        /* Size in bytes of the external representation, or -1. */
        public ssize_t size ();

        /* Copies the external representation into buffer, which must be at
         * least size() bytes. Returns 0 on success (libacl does not return
         * the byte count), or -1 with errno ERANGE if buffer is too small. */
        [CCode (instance_pos = 1.1)]
        public ssize_t copy_ext ([CCode (array_length_pos = 1.2, array_length_type = "ssize_t")] uint8[] buffer);

        /* Creates an ACL from its external representation. */
        public static List? copy_int ([CCode (array_length = false)] uint8[] buffer);
    }
}
