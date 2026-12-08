# libarchive RAR5 test archives — source and licence

Housekeeping 2026-12-08 (owner audit: RAR coverage). No tool on this Mac can write a RAR file (`which rar unrar`
finds nothing), so the RAR5 archives below are libarchive's own published test archives, written by WinRAR / rar 5
for libarchive's test suite.

- Source: libarchive 3.8.11 release tarball
  (https://github.com/libarchive/libarchive/releases/download/v3.8.11/libarchive-3.8.11.tar.gz,
  SHA-256 900fe9fc7237c2b04f090f3c3648de8fe597525771f5035016537ce2d667d12b), `libarchive/test/<name>.uu`, decoded with
  `uudecode`. Copied unmodified from the owner's local copy (another project of the owner's on this Mac,
  `mailin/Packages/ArchiveCore/Tests/ArchiveCoreTests/Fixtures/libarchive-rar`, whose MANIFEST records the same
  SHA-256 values).
- Licence: BSD 2-Clause, as libarchive. The full text is in `LICENSE-libarchive-BSD-2-Clause.txt` beside this file.
- Used by: `RAR5ArchiveTests`.

| file | what it covers | bytes | SHA-256 |
|---|---|---|---|
| test_read_format_rar5_stored.rar | method 0 (stored), one file | 109 | 35d75e315d164d2e329afc28f7d844f013271b4fcffd4ddd78efcdd114a383a7 |
| test_read_format_rar5_compressed.rar | LZ + Huffman, one file | 436 | 68f9d7e2662cd5bc5607ba9c6bf1edbf121cf3b08011a7d8643091791750a7c8 |
| test_read_format_rar5_multiple_files.rar | four compressed files | 1656 | 65305723965a55a89b7e120d54807c6ae30b69532712aa20d3934296799e923b |
| test_read_format_rar5_multiple_files_solid.rar | the same four, solid | 677 | 0aa2c652c06304dedd93019663c1d52d5e85055d5fdb8045bfcc4345b90b4a0f |
| test_read_format_rar5_solid.rar | seven files, solid | 1050 | 1149dda288494ab6c954d0e3f2a8831318aaf9c69e7da741729bb0c681f924b5 |
| test_read_format_rar5_blake2.rar | BLAKE2sp file hash instead of CRC-32 | 642 | e2889c7498cb8065b9fd2338b142a135b906576a30d24acaf44850cca6fb845a |
| test_read_format_rar5_arm.rar | the ARM filter (an ARMv7 executable) | 41082 | c5b149097c4f3e17239d80d6c9897c1a5aa98608d4f2e74e711bea5ef8ca85dd |
| test_read_format_rar5_multiarchive_solid.part01–04.rar | a solid archive split into four volumes | 13312 ×3, 3280 | 6607f575…6a26, eb119ed5…2fbd, e814c3db…12bd, 9ff5a4e6…9c9f |
| test_read_format_rar5_encrypted.rar | a.txt, c.txt plain; b.txt, d.txt password-protected | 391 | 72b69a1d5f5757511e683a9207166c60e91ce0846ae446b8b332b085f9e0ba48 |
| test_read_format_rar5_solid_encrypted.rar | solid, every file password-protected | 475 | 307de6b76f6b7cc3a221975e14b8a6d7a6b87a30fd1ee7a0e08e4333724e5657 |
| test_read_format_rar5_encrypted_filenames.rar | the list of files itself encrypted | 718 | b2b98004c9cbf4f2a4000380ad47a16dea99f2d50835b1602c40d724eb82c300 |
| test_read_format_rar5_truncated_huff.rar | damaged compressed data | 160 | e0b828fb606b4b3844423e8c346e1f77f77bf271dc8794346900c7370d700291 |

Not covered by any sample here: the DELTA, E8 and E8E9 filters (libarchive's `test_read_format_rar5_win32.rar` and
similar were not in the local copy), RAR5 archives with a recovery record or a locked flag, and RAR5 decryption
(the macOS libarchive cannot decrypt RAR5 at all — those members are reported "password-protected, not read").
