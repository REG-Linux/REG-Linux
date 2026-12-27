#!/usr/bin/env python3
"""Index the licence texts in the image: /usr/share/licenses/README.

Each package installs its <PKG>_LICENSE_FILES under /usr/share/licenses/<pkg>/
in its own install step (external.mk). This
post-build step lists every package that installed files into the target, with
its licence, and says which have no text there (none listed in its .mk, or a
prebuilt bundle whose texts only exist in its legal-info sources tar).

  install-licences.py <licences.txt> <packages-file-list.txt> <target dir>
"""
import os
import sys


def main(licences, file_list, target_dir):
    installed = set()
    with open(file_list) as f:
        for line in f:
            pkg = line.partition(",")[0].strip()
            if pkg:
                installed.add(pkg)
    licence = {}
    with open(licences) as f:
        for line in f:   # "<package> <licence>", from external.mk
            pkg, _, lic = line.strip().partition(" ")
            if pkg:
                licence[pkg] = lic.strip()

    root = os.path.join(target_dir, "usr/share/licenses")
    lines, without = [], 0
    for pkg in sorted(installed):
        has_text = os.path.isdir(os.path.join(root, pkg))
        without += not has_text
        lines.append(f"{pkg}: {licence.get(pkg) or 'unknown'}"
                     + ("" if has_text else "  [no text in this image]"))
    os.makedirs(root, exist_ok=True)
    with open(os.path.join(root, "README"), "w") as f:
        f.write("Licences of the packages in this image, one \"<package>: <licence>\" line\n"
                "each. Their texts are in the directory of the same name.\n\n")
        f.write("".join(l + "\n" for l in lines))
    print(f"install-licences: {len(lines)} packages, {without} without a licence text")
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    sys.exit(main(*sys.argv[1:]))
