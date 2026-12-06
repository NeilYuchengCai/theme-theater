#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Generate a valid Xcode project.pbxproj for the TijianApp iOS app."""
import os
import uuid

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "ThemeTheater")
PROJ = os.path.join(ROOT, "ThemeTheater.xcodeproj")

swifts = []
for dp, dn, fn in os.walk(SRC):
    for f in fn:
        if f.endswith(".swift"):
            rel = os.path.relpath(os.path.join(dp, f), ROOT)
            swifts.append(rel.replace(os.sep, "/"))
swifts.sort()

def uid(seed):
    # deterministic 24-hex uppercase ID
    return uuid.uuid5(uuid.NAMESPACE_DNS, "themetheater." + seed).hex.upper()[:24]

PBX_BUILD_FILE = []
PBX_FILE_REF = []
PBX_GROUP_CHILDREN_SOURCES = []
for s in swifts:
    fid = uid("file:" + s)
    bid = uid("build:" + s)
    name = os.path.basename(s)
    PBX_FILE_REF.append(
        f'\t\t{fid} /* {name} in Sources */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = "{name}"; sourceTree = "<group>"; }};'
    )
    PBX_BUILD_FILE.append(
        f'\t\t{bid} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {fid} /* {name} */; }};'
    )
    PBX_GROUP_CHILDREN_SOURCES.append(f'\t\t\t\t{fid} /* {name} in Sources */,')

# Group tree
ROOT_GROUP = uid("group.root")
APP_GROUP = uid("group.app")
CORE_GROUP = uid("group.core")
FEAT_GROUP = uid("group.features")
EXAM_GROUP = uid("group.exam")
DOC_GROUP = uid("group.doctor")
REP_GROUP = uid("group.report")
LIB_GROUP = uid("group.lib")
PRODUCT_REF = uid("file.product")
INFO_REF = uid("file.info")
ENT_REF = uid("file.entitlements")
ASSETS_REF = uid("file.assets")
ASSETS_BUILD = uid("build.assets")
ICONS_REF = uid("file.icons")
ICONS_BUILD = uid("build.icons")

# 备用图标 PNG（App 内可切换）
icons_dir = os.path.join(SRC, "Icons")
icon_files = []
if os.path.isdir(icons_dir):
    for f in sorted(os.listdir(icons_dir)):
        if f.lower().endswith(".png"):
            icon_files.append(f)
ICON_FILE_REFS = []
ICON_BUILD_FILES = []
ICON_GROUP_CHILDREN = []
for f in icon_files:
    fid = uid("iconfile:" + f)
    bid = uid("iconbuild:" + f)
    ICON_FILE_REFS.append(f'\t\t{fid} /* {f} */ = {{isa = PBXFileReference; lastKnownFileType = image.png; path = "{f}"; sourceTree = "<group>"; }};')
    ICON_BUILD_FILES.append(f'\t\t{bid} /* {f} in Resources */ = {{isa = PBXBuildFile; fileRef = {fid} /* {f} */; }};')
    ICON_GROUP_CHILDREN.append(f'\t\t\t\t{fid} /* {f} */,')

def group_children_for(folder_rel):
    out = []
    for s in swifts:
        d = os.path.dirname(s)
        if d == folder_rel:
            out.append(f'\t\t\t\t{uid("file:" + s)} /* {os.path.basename(s)} */,')
    return out

feat_root_children = group_children_for("ThemeTheater/Features")
core_children = group_children_for("ThemeTheater/Core")
exam_children = group_children_for("ThemeTheater/Features/Examination")
doc_children = group_children_for("ThemeTheater/Features/Doctor")
rep_children = group_children_for("ThemeTheater/Features/Report")
lib_children = group_children_for("ThemeTheater/Features/Library")
top_children = group_children_for("ThemeTheater")

PROJECT = uid("project")
TARGET = uid("target")
PRODUCTS_GROUP = uid("group.products")
SOURCES_PHASE = uid("phase.sources")
FRAMEWORKS_PHASE = uid("phase.frameworks")
RESOURCES_PHASE = uid("phase.resources")
CONFIG_LIST_PROJ = uid("configlist.proj")
CONFIG_LIST_TARGET = uid("configlist.target")
CONFIG_DEBUG_PROJ = uid("config.debug.proj")
CONFIG_RELEASE_PROJ = uid("config.release.proj")
CONFIG_DEBUG_TARGET = uid("config.debug.target")
CONFIG_RELEASE_TARGET = uid("config.release.target")
BUILD_FILE_IDS = [uid("build:" + s) for s in swifts]

pbx = f'''// !$*UTF8*$!
{{
\tarchiveVersion = 1;
\tclasses = {{
\t}};
\tobjectVersion = 56;
\tobjects = {{

/* Begin PBXBuildFile section */
{chr(10).join(PBX_BUILD_FILE)}
\t\t{uid("build:Info.plist")} /* Info.plist in Resources */ = {{isa = PBXBuildFile; fileRef = {INFO_REF} /* Info.plist */; }};
\t\t		{ASSETS_BUILD} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {ASSETS_REF} /* Assets.xcassets */; }};
{chr(10).join(ICON_BUILD_FILES)}
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
{chr(10).join(PBX_FILE_REF)}
\t\t{PRODUCT_REF} /* ThemeTheater.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = ThemeTheater.app; sourceTree = BUILT_PRODUCTS_DIR; }};
\t\t{INFO_REF} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; }};
\t\t{ENT_REF} /* ThemeTheater.entitlements */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = ThemeTheater.entitlements; sourceTree = "<group>"; }};
\t\t		{ASSETS_REF} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = "<group>"; }};
{chr(10).join(ICON_FILE_REFS)}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
\t\t{FRAMEWORKS_PHASE} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
\t\t{ROOT_GROUP} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{APP_GROUP} /* ThemeTheater */,
\t\t\t\t{PRODUCTS_GROUP} /* Products */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{PRODUCTS_GROUP} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{PRODUCT_REF} /* ThemeTheater.app */,
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{APP_GROUP} /* ThemeTheater */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{INFO_REF} /* Info.plist */,
\t\t\t\t{ASSETS_REF} /* Assets.xcassets */,
\t\t\t\t{ICONS_REF} /* Icons */,
\t\t\t\t{ENT_REF} /* ThemeTheater.entitlements */,
\t\t\t\t{CORE_GROUP} /* Core */,
\t\t\t\t{FEAT_GROUP} /* Features */,
{chr(10).join(top_children)}
\t\t\t);
\t\t\tpath = ThemeTheater;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{ICONS_REF} /* Icons */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{chr(10).join(ICON_GROUP_CHILDREN)}
\t\t\t);
\t\t\tpath = Icons;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{CORE_GROUP} /* Core */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{chr(10).join(core_children)}
\t\t\t);
\t\t\tpath = Core;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{FEAT_GROUP} /* Features */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{EXAM_GROUP} /* Examination */,
\t\t\t\t{DOC_GROUP} /* Doctor */,
\t\t\t\t{REP_GROUP} /* Report */,
\t\t\t\t{LIB_GROUP} /* Library */,
{chr(10).join(feat_root_children)}
\t\t\t);
\t\t\tpath = Features;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{EXAM_GROUP} /* Examination */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{chr(10).join(exam_children)}
\t\t\t);
\t\t\tpath = Examination;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{DOC_GROUP} /* Doctor */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{chr(10).join(doc_children)}
\t\t\t);
\t\t\tpath = Doctor;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{REP_GROUP} /* Report */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{chr(10).join(rep_children)}
\t\t\t);
\t\t\tpath = Report;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{LIB_GROUP} /* Library */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{chr(10).join(lib_children)}
\t\t\t);
\t\t\tpath = Library;
\t\t\tsourceTree = "<group>";
\t\t}};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
\t\t{TARGET} /* ThemeTheater */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {CONFIG_LIST_TARGET} /* Build configuration list for PBXNativeTarget "TijianApp" */;
\t\t\tbuildPhases = (
\t\t\t\t{SOURCES_PHASE} /* Sources */,
\t\t\t\t{FRAMEWORKS_PHASE} /* Frameworks */,
\t\t\t\t{RESOURCES_PHASE} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = ThemeTheater;
\t\t\tproductName = ThemeTheater;
\t\t\tproductReference = {PRODUCT_REF} /* ThemeTheater.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
\t\t{PROJECT} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastSwiftUpdateCheck = 1500;
\t\t\t\tLastUpgradeCheck = 1500;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{TARGET} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {CONFIG_LIST_PROJ} /* Build configuration list for PBXProject "TijianApp" */;
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {ROOT_GROUP};
\t\t\tproductRefGroup = {PRODUCTS_GROUP} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{TARGET} /* ThemeTheater */,
\t\t\t);
\t\t}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
\t\t{RESOURCES_PHASE} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{ASSETS_BUILD} /* Assets.xcassets in Resources */,
{chr(10).join(chr(9)*4 + uid('iconbuild:'+f) + ' /* ' + f + ' in Resources */,' for f in icon_files)}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
\t\t{SOURCES_PHASE} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{chr(10).join(chr(9) * 4 + x + " /* in Sources */," for x in BUILD_FILE_IDS)}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXSourcesBuildPhase section */

/* Begin XCBuildConfiguration section */
\t\t{CONFIG_DEBUG_PROJ} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{CONFIG_RELEASE_PROJ} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\t\tENABLE_NS_ASSERTIONS = NO;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-O";
\t\t\t\tVALIDATE_PRODUCT = YES;
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{CONFIG_DEBUG_TARGET} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = ThemeTheater/ThemeTheater.entitlements;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tDEVELOPMENT_TEAM = "";
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = ThemeTheater/Info.plist;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.local.themetheater.app;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{CONFIG_RELEASE_TARGET} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = ThemeTheater/ThemeTheater.entitlements;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tDEVELOPMENT_TEAM = "";
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = ThemeTheater/Info.plist;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.local.themetheater.app;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Release;
\t\t}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
\t\t{CONFIG_LIST_PROJ} /* Build configuration list for PBXProject "TijianApp" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{CONFIG_DEBUG_PROJ} /* Debug */,
\t\t\t\t{CONFIG_RELEASE_PROJ} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{CONFIG_LIST_TARGET} /* Build configuration list for PBXNativeTarget "TijianApp" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{CONFIG_DEBUG_TARGET} /* Debug */,
\t\t\t\t{CONFIG_RELEASE_TARGET} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
/* End XCConfigurationList section */
\t}};
\trootObject = {PROJECT} /* Project object */;
}}
'''

os.makedirs(PROJ, exist_ok=True)
with open(os.path.join(PROJ, "project.pbxproj"), "w", encoding="utf-8") as f:
    f.write(pbx)
print("Generated project.pbxproj with", len(swifts), "Swift files")
for s in swifts:
    print("  ", s)
