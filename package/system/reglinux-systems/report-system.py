#
# Emulator availability report (scripts/linux/systemsReport.sh): for every
# board config, which emulators/cores of es_systems.yml it builds, the
# defaults from reglinux-launcher-defaults, and the explanations of
# systems-explanations.yml. Prints JSON keyed by image (the devices of
# BR2_TARGET_REGLINUX_IMAGES), read by systemsReport.html.
#
import yaml
import re
import argparse
import json
import os
import sys


class SortedListEncoder(json.JSONEncoder):
    def encode(self, obj):
        def sort_lists(item):
            if isinstance(item, list):
                return sorted(sort_lists(i) for i in item)
            elif isinstance(item, dict):
                return {k: sort_lists(v) for k, v in item.items()}
            else:
                return item

        return super(SortedListEncoder, self).encode(sort_lists(obj))


class EsSystemConf:
    @staticmethod
    def hasRedFlag(nb_variants, nb_explanations, nb_all_explanations):
        if nb_variants == 0 and nb_all_explanations == 0:
            return True
        if nb_variants == 0 and nb_all_explanations >= 1:
            return False
        if nb_variants == 1:
            return False
        if nb_variants == nb_explanations:
            return False
        return True

    @staticmethod
    def find_boards_from_config(config):
        if "BR2_TARGET_REGLINUX_IMAGES" not in config:
            return []
        dirs = config["BR2_TARGET_REGLINUX_IMAGES"][1:-1].split(" ")
        boards = []
        for dir in dirs:
            boards.append(os.path.basename(dir))
        return boards

    @staticmethod
    def generate(rulesYaml, explanationsYaml, configsDir, defaultsDir):
        rules = yaml.safe_load(open(rulesYaml, "r"))
        explanations = yaml.safe_load(open(explanationsYaml, "r"))
        result_archs = {}

        systemsConfig = yaml.safe_load(
            open(defaultsDir + "/launcher-defaults.yml", "r")
        )

        for configFile in os.listdir(configsDir):
            arch = configFile.replace("config_", "")
            config = EsSystemConf.loadConfig(configsDir + "/" + configFile)
            # Plenty of boards have no per-SoC overlay (x86_64_v3, l4t,
            # mini, ...) — the base defaults are the whole story there.
            # The `is None` check below only catches an EMPTY file; open()
            # raises FileNotFoundError first, so the existence test is load
            # bearing.
            # The overlay a board ships is picked by the ifeq chain of
            # reglinux-launcher-defaults.mk (x86_64_v3 -> x86_64...),
            # not by the board name: use the same chain.
            soc = EsSystemConf.launcherDefaultsSoc(config, defaultsDir)
            archFile = defaultsDir + "/launcher-defaults-" + (soc or "none") + ".yml"
            archSystemsConfig = None
            if os.path.exists(archFile):
                archSystemsConfig = yaml.safe_load(open(archFile, "r"))
            if archSystemsConfig is None:
                archSystemsConfig = {}
            result_systems = {}
            boards = EsSystemConf.find_boards_from_config(config)
            for system in rules:
                # default emulator
                defaultEmulator = None
                if EsSystemConf.keys_exists(archSystemsConfig, system, "emulator"):
                    defaultEmulator = archSystemsConfig[system]["emulator"]
                elif EsSystemConf.keys_exists(systemsConfig, system, "emulator"):
                    defaultEmulator = systemsConfig[system]["emulator"]

                # default core
                defaultCore = None
                if EsSystemConf.keys_exists(archSystemsConfig, system, "core"):
                    defaultCore = archSystemsConfig[system]["core"]
                elif EsSystemConf.keys_exists(systemsConfig, system, "core"):
                    defaultCore = systemsConfig[system]["core"]

                emulators = EsSystemConf.listEmulators(
                    arch,
                    system,
                    rules[system],
                    explanations,
                    config,
                    defaultEmulator,
                    defaultCore,
                )
                if any(emulators["emulators"]):
                    emulators["red_flag"] = EsSystemConf.hasRedFlag(
                        emulators["nb_variants"],
                        emulators["nb_explanations"],
                        emulators["nb_all_explanations"],
                    )
                    result_systems[system] = emulators
            for board in boards:
                result_archs[board] = result_systems

        print(json.dumps(result_archs, indent=2, sort_keys=True, cls=SortedListEncoder))

    # REGLINUX_LAUNCHER_DEFAULTS_SOC of reglinux-launcher-defaults.mk for
    # this .config: first "ifeq ($(SYMBOL),y)" whose symbol is set
    @staticmethod
    def launcherDefaultsSoc(config, defaultsDir):
        mk = os.path.join(os.path.dirname(os.path.abspath(defaultsDir)),
                          "reglinux-launcher-defaults.mk")
        sym = None
        with open(mk) as fp:
            for line in fp:
                m = re.search(r"ifeq \(\$\((BR2_[A-Z0-9_]+)\),y\)", line)
                if m:
                    sym = m.group(1)
                    continue
                m = re.search(r"^\s*REGLINUX_LAUNCHER_DEFAULTS_SOC\s*=\s*(\S+)", line)
                if m and sym is not None:
                    if sym in config:
                        return m.group(1)
                    sym = None
        return None

    # Loads the .config file
    @staticmethod
    def loadConfig(configFile):
        config = {}
        with open(configFile) as fp:
            line = fp.readline()
            while line:
                m = re.search("^([^ ]+)=[ ]*(.*)[ ]*$", line)
                if m:
                    if m.group(2) == "y":
                        config[m.group(1)] = 1
                    else:
                        config[m.group(1)] = m.group(2)
                line = fp.readline()
        return config

    # Returns the validity of prerequisites
    @staticmethod
    def isValidRequirements(config, requirements):
        if len(requirements) == 0:
            return True
        for requirement in requirements:
            if isinstance(requirement, list):
                subreq = False
                for reqitem in requirement:
                    if reqitem in config:
                        subreq = True
                if subreq:
                    return True
            else:
                if requirement in config:
                    return True
        return False

    @staticmethod
    def listEmulators(
        arch, system, data, explanationsYaml, config, defaultEmulator, defaultCore
    ):
        emulators_result = {}
        nb_variants = 0
        nb_all_variants = 0
        nb_explanations = 0
        nb_all_explanations = 0

        defaultFound = False

        emulators = {}
        if "emulators" in data:
            emulators = data["emulators"]

        for emulator in sorted(emulators):
            emulatorData = data["emulators"][emulator]
            result_cores = {}
            for core in sorted(emulatorData):
                result_cores[core] = {}
                nb_all_variants += 1
                if EsSystemConf.isValidRequirements(
                    config, emulatorData[core]["requireAnyOf"]
                ):
                    result_cores[core]["enabled"] = True
                    nb_variants += 1
                    # tell why this core is selected
                    if EsSystemConf.keys_exists(
                        explanationsYaml, arch, system, emulator, core, "explanation"
                    ):
                        result_cores[core]["explanation"] = explanationsYaml[arch][
                            system
                        ][emulator][core]["explanation"]
                        nb_explanations += 1
                    elif EsSystemConf.keys_exists(
                        explanationsYaml,
                        "default",
                        system,
                        emulator,
                        core,
                        "explanation",
                    ):
                        result_cores[core]["explanation"] = explanationsYaml["default"][
                            system
                        ][emulator][core]["explanation"]
                        nb_explanations += 1
                    else:
                        result_cores[core]["explanation"] = None
                    # flags - flags are cumulative
                    setFlags = []
                    if EsSystemConf.keys_exists(
                        explanationsYaml, arch, system, emulator, core, "flags"
                    ):
                        setFlags += explanationsYaml[arch][system][emulator][core][
                            "flags"
                        ]
                    if EsSystemConf.keys_exists(
                        explanationsYaml, "default", system, emulator, core, "flags"
                    ):
                        setFlags += explanationsYaml["default"][system][emulator][core][
                            "flags"
                        ]
                    result_cores[core]["flags"] = setFlags
                    # default or not
                    if emulator == defaultEmulator and core == defaultCore:
                        result_cores[core]["default"] = True
                        defaultFound = True
                    else:
                        result_cores[core]["default"] = False
                else:
                    # explanations tell why a core is not enabled too
                    result_cores[core]["enabled"] = False
                    if EsSystemConf.keys_exists(
                        explanationsYaml, arch, system, emulator, core, "explanation"
                    ):
                        result_cores[core]["explanation"] = explanationsYaml[arch][
                            system
                        ][emulator][core]["explanation"]
                        nb_all_explanations += 1
                    elif EsSystemConf.keys_exists(
                        explanationsYaml,
                        "default",
                        system,
                        emulator,
                        core,
                        "explanation",
                    ):
                        result_cores[core]["explanation"] = explanationsYaml["default"][
                            system
                        ][emulator][core]["explanation"]
                        nb_all_explanations += 1
                    else:
                        result_cores[core]["explanation"] = None
            emulators_result[emulator] = result_cores

        # A default the board does not build is a launcher-defaults bug: list
        # it (stderr + "default_missing") instead of stopping at the first one.
        default_missing = nb_variants > 0 and not defaultFound
        if default_missing:
            sys.stderr.write(
                "default core ({}/{}) not enabled for {}/{}\n".format(
                    defaultEmulator, defaultCore, arch, system
                )
            )

        result = {}
        result["name"] = data["name"]
        result["nb_variants"] = nb_variants
        result["nb_all_variants"] = nb_all_variants
        result["nb_explanations"] = nb_explanations
        result["nb_all_explanations"] = nb_all_explanations
        result["emulators"] = emulators_result
        result["default_missing"] = default_missing
        return result

    @staticmethod
    def keys_exists(element, *keys):
        """
        Check if *keys (nested) exists in `element` (dict).
        """
        if not isinstance(element, dict):
            raise AttributeError("keys_exists() expects dict as first argument.")
        if len(keys) == 0:
            raise AttributeError(
                "keys_exists() expects at least two arguments, one given."
            )

        _element = element
        for key in keys:
            try:
                _element = _element[key]
            except KeyError:
                return False
        return True


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("yml", help="es_systems.yml definition file")
    parser.add_argument("explanationsYaml", help="explanations.yml definition file")
    parser.add_argument(
        "defaultsDir", help="directory containing defaults cores configs"
    )
    parser.add_argument(
        "configsDir", help="directory containing config buildroot files"
    )
    args = parser.parse_args()
    EsSystemConf.generate(
        args.yml, args.explanationsYaml, args.configsDir, args.defaultsDir
    )
