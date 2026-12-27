#import "unarchive.h"

#include "archive.h"
#include "archive_entry.h"
#include <limits.h>
#include <stdlib.h>
#include <string.h>

static int
copy_data(struct archive *ar, struct archive *aw, NSProgress *progress)
{
  int r;
  const void *buff;
  size_t size;
  la_int64_t offset;

  for (;;) {
    r = archive_read_data_block(ar, &buff, &size, &offset);
    if (r == ARCHIVE_EOF)
      return (ARCHIVE_OK);
    if (r < ARCHIVE_OK)
      return (r);
    r = archive_write_data_block(aw, buff, size, offset);
    if (r < ARCHIVE_OK) {
      fprintf(stderr, "%s\n", archive_error_string(aw));
      return (r);
    }
    if (progress) {
      progress.completedUnitCount += (int64_t)size;
    }
  }
}

/// Normalizes an archive entry pathname and rejects Zip Slip traversal ("..") or absolute escapes.
static NSString *
safeNormalizedRelativePath(NSString *rawEntryPath)
{
    if (!rawEntryPath || rawEntryPath.length == 0) {
        return nil;
    }
    // Convert Windows backslashes to POSIX separators
    NSString *normalized = [rawEntryPath stringByReplacingOccurrencesOfString:@"\\" withString:@"/"];

    // Drop leading "./" or "/" prefixes safely while checking every path component
    NSArray<NSString *> *parts = [normalized componentsSeparatedByString:@"/"];
    NSMutableArray<NSString *> *cleanParts = [NSMutableArray arrayWithCapacity:parts.count];
    for (NSString *part in parts) {
        if (part.length == 0 || [part isEqualToString:@"."]) {
            continue;
        }
        if ([part isEqualToString:@".."]) {
            return nil; // Block path traversal
        }
        [cleanParts addObject:part];
    }

    if (cleanParts.count == 0) {
        return @"";
    }
    return [cleanParts componentsJoinedByString:@"/"];
}

int extract(NSString* fileToExtract, NSString* extractionPath, NSProgress* progress)
{
    struct archive *a;
    struct archive *ext;
    struct archive_entry *entry;
    int flags;
    int r;
    int finalStatus = 0;

    if (!fileToExtract || !extractionPath) {
        return 1;
    }

    // Ensure destination directory exists and resolve its canonical real path
    // (preserving /private/var/... instead of stringByStandardizingPath which strips /private on iOS).
    [[NSFileManager defaultManager] createDirectoryAtPath:extractionPath
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:nil];
    char resolvedBase[PATH_MAX];
    NSString *baseCanonical = nil;
    if (realpath(extractionPath.fileSystemRepresentation, resolvedBase) != NULL) {
        baseCanonical = [NSString stringWithUTF8String:resolvedBase];
    } else {
        baseCanonical = extractionPath;
    }
    NSString *basePrefix = [baseCanonical hasSuffix:@"/"] ? baseCanonical : [baseCanonical stringByAppendingString:@"/"];

    /* Select which attributes we want to restore.
     * Note: Avoid ARCHIVE_EXTRACT_SECURE_SYMLINKS on absolute paths because /var -> /private/var
     * and legitimate app frameworks contain internal symlinks. Zip Slip is enforced below via
     * strict component-level traversal validation.
     */
    flags = ARCHIVE_EXTRACT_TIME;
    flags |= ARCHIVE_EXTRACT_PERM;
    flags |= ARCHIVE_EXTRACT_SECURE_NODOTDOT;

    // Calculate decompressed size
    a = archive_read_new();
    archive_read_support_format_all(a);
    archive_read_support_filter_all(a);
    if ((r = archive_read_open_filename(a, fileToExtract.fileSystemRepresentation, 131072))) {
        fprintf(stderr, "[VYNEX] Failed to open archive (size pass): %s\n", archive_error_string(a) ?: "unknown");
        archive_read_free(a);
        return 1;
    }
    int64_t totalSize = 0;
    while ((r = archive_read_next_header(a, &entry)) != ARCHIVE_EOF) {
        if (r < ARCHIVE_OK)
            fprintf(stderr, "%s\n", archive_error_string(a));
        if (r < ARCHIVE_WARN) {
            archive_read_close(a);
            archive_read_free(a);
            return 1;
        }
        la_int64_t entrySize = archive_entry_size(entry);
        if (entrySize > 0) {
            totalSize += entrySize;
        }
    }
    if (progress && totalSize > 0) {
        progress.totalUnitCount = totalSize;
    }
    archive_read_close(a);
    archive_read_free(a);

    // Re-open the archive and extract
    a = archive_read_new();
    archive_read_support_format_all(a);
    archive_read_support_filter_all(a);
    if ((r = archive_read_open_filename(a, fileToExtract.fileSystemRepresentation, 131072))) {
        fprintf(stderr, "[VYNEX] Failed to open archive (extract pass): %s\n", archive_error_string(a) ?: "unknown");
        archive_read_free(a);
        return 1;
    }
    ext = archive_write_disk_new();
    archive_write_disk_set_options(ext, flags);
    archive_write_disk_set_standard_lookup(ext);

    while ((r = archive_read_next_header(a, &entry)) != ARCHIVE_EOF) {
        if (r == ARCHIVE_EOF)
            break;
        if (r < ARCHIVE_OK)
            fprintf(stderr, "%s\n", archive_error_string(a));
        if (r < ARCHIVE_WARN) {
            finalStatus = r;
            break;
        }

        const char *rawPath = archive_entry_pathname(entry);
        if (!rawPath) {
            continue;
        }
        NSString *currentFile = [NSString stringWithUTF8String:rawPath];
        if (!currentFile) {
            // Fallback for non-UTF8 legacy ZIP filenames
            currentFile = [NSString stringWithCString:rawPath encoding:NSISOLatin1StringEncoding];
        }
        if (!currentFile) {
            continue;
        }

        NSString *safeRel = safeNormalizedRelativePath(currentFile);
        if (!safeRel) {
            fprintf(stderr, "[VYNEX] Blocked unsafe archive path: %s\n", rawPath);
            finalStatus = ARCHIVE_FAILED;
            break;
        }
        if (safeRel.length == 0) {
            continue;
        }

        // Skip macOS metadata resource fork folders
        if ([safeRel isEqualToString:@"__MACOSX"] || [safeRel hasPrefix:@"__MACOSX/"]) {
            continue;
        }

        NSString *fullOutputPath = [baseCanonical stringByAppendingPathComponent:safeRel];
        if (![fullOutputPath isEqualToString:baseCanonical] && ![fullOutputPath hasPrefix:basePrefix]) {
            fprintf(stderr, "[VYNEX] Blocked archive path outside target dir: %s\n", rawPath);
            finalStatus = ARCHIVE_FAILED;
            break;
        }

        // Rebase absolute symlink targets only if they attempt traversal outside extractionPath;
        // relative internal framework symlinks remain untouched.
        const char *rawSymlink = archive_entry_symlink(entry);
        if (rawSymlink) {
            NSString *symlinkTarget = [NSString stringWithUTF8String:rawSymlink];
            if ([symlinkTarget hasPrefix:@"/"]) {
                fprintf(stderr, "[VYNEX] Skipping absolute symlink in archive: %s -> %s\n", rawPath, rawSymlink);
                continue;
            }
        }

        archive_entry_set_pathname(entry, fullOutputPath.fileSystemRepresentation);

        r = archive_write_header(ext, entry);
        if (r < ARCHIVE_OK) {
            fprintf(stderr, "[VYNEX] write_header error (%s): %s\n", rawPath, archive_error_string(ext) ?: "unknown");
        }
        if (r < ARCHIVE_WARN) {
            finalStatus = r;
            break;
        }

        BOOL isRegularFile = (archive_entry_filetype(entry) == AE_IFREG);
        if (r >= ARCHIVE_WARN && (archive_entry_size(entry) > 0 || isRegularFile)) {
            r = copy_data(a, ext, progress);
            if (r < ARCHIVE_OK) {
                fprintf(stderr, "[VYNEX] copy_data error (%s): %s\n", rawPath, archive_error_string(ext) ?: "unknown");
            }
            if (r < ARCHIVE_WARN) {
                finalStatus = r;
                break;
            }
        }

        r = archive_write_finish_entry(ext);
        if (r < ARCHIVE_OK) {
            fprintf(stderr, "[VYNEX] finish_entry error (%s): %s\n", rawPath, archive_error_string(ext) ?: "unknown");
        }
        if (r < ARCHIVE_WARN) {
            finalStatus = r;
            break;
        }
    }

    archive_read_close(a);
    archive_read_free(a);
    archive_write_close(ext);
    archive_write_free(ext);

    return finalStatus;
}
