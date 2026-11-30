from pathlib import Path
import json, hashlib, textwrap
from PIL import Image, ImageDraw, ImageFilter
root=Path(__file__).parent
icon_path=root/'CleanUp/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png'
S=1024
im=Image.new('RGBA',(S,S))
p=im.load()
for y in range(S):
    for x in range(S):
        t=.6*(x/S)+.4*(y/S)
        p[x,y]=(int(238-23*t),int(241-16*t),int(254-3*t),255)
layer=Image.new('RGBA',(S,S))
d=ImageDraw.Draw(layer)
# CleanUp emblem: overlapping rounded translucent cards in lavenders/blue.
d.rounded_rectangle((280,280,665,740),radius=92,fill=(154,122,247,180),outline=(140,99,245,205),width=18)
layer=layer.rotate(17,Image.Resampling.BICUBIC)
im=Image.alpha_composite(im,layer)
layer2=Image.new('RGBA',(S,S));d=ImageDraw.Draw(layer2)
d.rounded_rectangle((340,275,727,751),radius=90,fill=(57,117,249,230))
d.rounded_rectangle((371,307,694,715),radius=62,fill=(87,164,253,222))
d.polygon([(370,640),(480,505),(554,566),(634,425),(694,522),(694,700),(370,700)], fill=(31,103,226,135))
im=Image.alpha_composite(im,layer2)
d=ImageDraw.Draw(im)
d.rounded_rectangle((340,275,727,751),radius=90,outline=(245,250,255,228),width=20)
im.convert('RGB').save(icon_path, quality=95)
(icon_path.parent/'Contents.json').write_text(json.dumps({'images':[{'filename':'AppIcon-1024.png','idiom':'universal','platform':'ios','size':'1024x1024'}],'info':{'author':'xcode','version':1}},indent=2))
(root/'CleanUp/Resources/Assets.xcassets/Contents.json').write_text(json.dumps({'info':{'author':'xcode','version':1}},indent=2))
(root/'CleanUp/Resources/PrivacyInfo.xcprivacy').write_text('''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
 <key>NSPrivacyTracking</key><false/>
 <key>NSPrivacyCollectedDataTypes</key><array/>
 <key>NSPrivacyAccessedAPITypes</key><array><dict>
  <key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategoryUserDefaults</string>
  <key>NSPrivacyAccessedAPITypeReasons</key><array><string>CA92.1</string></array>
 </dict></array>
</dict></plist>
''')

# Create a portable Xcode project with explicit PBX groups, targets and build phases.
files=sorted([str(p.relative_to(root)) for p in (root/'CleanUp').rglob('*.swift')])
tests=['CleanUpTests/SelectionEngineTests.swift']
ui_tests=['CleanUpUITests/CleanUpUITests.swift']
assets=['CleanUp/Resources/Assets.xcassets','CleanUp/Resources/PrivacyInfo.xcprivacy']

def uuid(s): return hashlib.sha1(s.encode()).hexdigest()[:24].upper()

def pbxpath(s):return f'"{s}"'
O={}
def add(k,body): O[uuid(k)]=body; return uuid(k)
for file in files+tests+ui_tests+assets:
    ftype='sourcecode.swift' if file.endswith('.swift') else ('folder.assetcatalog' if file.endswith('.xcassets') else 'text.xml')
    add('ref_'+file, f'isa = PBXFileReference; lastKnownFileType = {ftype}; path = {pbxpath(file)}; sourceTree = "<group>";')
for label,ftype,path in [('app_product','wrapper.application','CleanUp.app'),('tests_product','wrapper.cfbundle','CleanUpTests.xctest'),('ui_tests_product','wrapper.cfbundle','CleanUpUITests.xctest')]:
    add(label,f'isa = PBXFileReference; explicitFileType = {ftype}; includeInIndex = 0; path = {path}; sourceTree = BUILT_PRODUCTS_DIR;')
for f in files+tests+ui_tests+assets:
    add('build_'+f,f'isa = PBXBuildFile; fileRef = {uuid("ref_"+f)};')
add('main_group',f'''isa = PBXGroup; children = ( {uuid('app_group')}, {uuid('tests_group')}, {uuid('ui_tests_group')}, {uuid('products_group')} ); sourceTree = "<group>";''')
add('app_group','isa = PBXGroup; name = CleanUp; children = ('+', '.join(uuid('ref_'+f) for f in files+assets)+'); sourceTree = "<group>";')
add('tests_group','isa = PBXGroup; name = CleanUpTests; children = ('+', '.join(uuid('ref_'+f) for f in tests)+'); sourceTree = "<group>";')
add('ui_tests_group','isa = PBXGroup; name = CleanUpUITests; children = ('+', '.join(uuid('ref_'+f) for f in ui_tests)+'); sourceTree = "<group>";')
add('products_group',f'''isa = PBXGroup; name = Products; children = ({uuid('app_product')}, {uuid('tests_product')}, {uuid('ui_tests_product')}); sourceTree = "<group>";''')
add('app_sources','isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ('+', '.join(uuid('build_'+f) for f in files)+'); runOnlyForDeploymentPostprocessing = 0;')
add('test_sources','isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ('+', '.join(uuid('build_'+f) for f in tests)+'); runOnlyForDeploymentPostprocessing = 0;')
add('ui_test_sources','isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ('+', '.join(uuid('build_'+f) for f in ui_tests)+'); runOnlyForDeploymentPostprocessing = 0;')
add('app_resources','isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ('+', '.join(uuid('build_'+f) for f in assets)+'); runOnlyForDeploymentPostprocessing = 0;')
add('empty_resources','isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;')
add('empty_frameworks_app','isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;')
add('empty_resources_ui','isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;')
add('empty_frameworks_ui','isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;')
add('empty_frameworks_tests','isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;')

app_settings='''ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
        CODE_SIGN_STYLE = Automatic;
        DEVELOPMENT_TEAM = UK4UQCQ57G;
        GENERATE_INFOPLIST_FILE = YES;
        INFOPLIST_KEY_CFBundleDisplayName = CleanUp;
        INFOPLIST_KEY_NSPhotoLibraryUsageDescription = "CleanUp a besoin de votre accord pour trier les captures, les photos et les vidéos et supprimer uniquement les éléments que vous confirmez.";
        IPHONEOS_DEPLOYMENT_TARGET = 17.0;
        MARKETING_VERSION = 1.0.0;
        CURRENT_PROJECT_VERSION = 1;
        PRODUCT_BUNDLE_IDENTIFIER = fr.yaroconsulting.cleanup;
        PRODUCT_NAME = "$(TARGET_NAME)";
        SWIFT_VERSION = 5.0;
        TARGETED_DEVICE_FAMILY = 1;
        SUPPORTS_MACCATALYST = NO;
        INFOPLIST_KEY_UILaunchScreen_Generation = YES;
        INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;'''
test_settings='''CODE_SIGN_STYLE = Automatic;
        GENERATE_INFOPLIST_FILE = YES;
        IPHONEOS_DEPLOYMENT_TARGET = 17.0;
        PRODUCT_BUNDLE_IDENTIFIER = fr.yaroconsulting.cleanup.tests;
        PRODUCT_NAME = "$(TARGET_NAME)";
        SWIFT_VERSION = 5.0;
        TARGETED_DEVICE_FAMILY = 1;
        TEST_HOST = "$(BUILT_PRODUCTS_DIR)/CleanUp.app/CleanUp";
        BUNDLE_LOADER = "$(TEST_HOST)";'''
ui_test_settings='''CODE_SIGN_STYLE = Automatic;
        GENERATE_INFOPLIST_FILE = YES;
        IPHONEOS_DEPLOYMENT_TARGET = 17.0;
        PRODUCT_BUNDLE_IDENTIFIER = fr.yaroconsulting.cleanup.uitests;
        PRODUCT_NAME = "$(TARGET_NAME)";
        SWIFT_VERSION = 5.0;
        TARGETED_DEVICE_FAMILY = 1;
        TEST_TARGET_NAME = CleanUp;'''
project_settings='''ALWAYS_SEARCH_USER_PATHS = NO;
        CLANG_ENABLE_MODULES = YES;
        CLANG_ENABLE_OBJC_ARC = YES;
        SDKROOT = iphoneos;
        SWIFT_OPTIMIZATION_LEVEL = "-Onone";'''
for target,settings in [('app',app_settings),('test',test_settings),('ui_test',ui_test_settings),('project',project_settings)]:
    for config in ['Debug','Release']:
        extra='\n        DEBUG_INFORMATION_FORMAT = dwarf;\n        ENABLE_TESTABILITY = YES;' if config=='Debug' else '\n        SWIFT_OPTIMIZATION_LEVEL = "-O";'
        add(f'{target}_{config}',f'isa = XCBuildConfiguration; buildSettings = {{ {settings} {extra} }}; name = {config};')
    add(f'{target}_configs',f'''isa = XCConfigurationList; buildConfigurations = ({uuid(target+'_Debug')}, {uuid(target+'_Release')}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;''')
add('proxy', f'''isa = PBXContainerItemProxy; containerPortal = {uuid('project')}; proxyType = 1; remoteGlobalIDString = {uuid('app_target')}; remoteInfo = CleanUp;''')
add('dependency',f'''isa = PBXTargetDependency; target = {uuid('app_target')}; targetProxy = {uuid('proxy')};''')
add('app_target',f'''isa = PBXNativeTarget; buildConfigurationList = {uuid('app_configs')}; buildPhases = ({uuid('app_sources')}, {uuid('empty_frameworks_app')}, {uuid('app_resources')}); buildRules = (); dependencies = (); name = CleanUp; productName = CleanUp; productReference = {uuid('app_product')}; productType = "com.apple.product-type.application";''')
add('test_target',f'''isa = PBXNativeTarget; buildConfigurationList = {uuid('test_configs')}; buildPhases = ({uuid('test_sources')}, {uuid('empty_frameworks_tests')}, {uuid('empty_resources')}); buildRules = (); dependencies = ({uuid('dependency')}); name = CleanUpTests; productName = CleanUpTests; productReference = {uuid('tests_product')}; productType = "com.apple.product-type.bundle.unit-test";''')
add('ui_test_target',f'''isa = PBXNativeTarget; buildConfigurationList = {uuid('ui_test_configs')}; buildPhases = ({uuid('ui_test_sources')}, {uuid('empty_frameworks_ui')}, {uuid('empty_resources_ui')}); buildRules = (); dependencies = ({uuid('dependency')}); name = CleanUpUITests; productName = CleanUpUITests; productReference = {uuid('ui_tests_product')}; productType = "com.apple.product-type.bundle.ui-testing";''')
add('project',f'''isa = PBXProject; attributes = {{ BuildIndependentTargetsInParallel = YES; LastUpgradeCheck = 1600; TargetAttributes = {{ {uuid('app_target')} = {{ CreatedOnToolsVersion = 16.0; }}; {uuid('test_target')} = {{ CreatedOnToolsVersion = 16.0; TestTargetID = {uuid('app_target')}; }}; {uuid('ui_test_target')} = {{ CreatedOnToolsVersion = 16.0; TestTargetID = {uuid('app_target')}; }}; }}; }}; buildConfigurationList = {uuid('project_configs')}; compatibilityVersion = "Xcode 14.0"; developmentRegion = fr; hasScannedForEncodings = 0; knownRegions = (fr, en, Base); mainGroup = {uuid('main_group')}; productRefGroup = {uuid('products_group')}; projectDirPath = ""; projectRoot = ""; targets = ({uuid('app_target')}, {uuid('test_target')}, {uuid('ui_test_target')});''')
body='\n'.join(f'\t\t{key} /* {key} */ = {{ {val} }};' for key,val in O.items())
pbx=f'''// !$*UTF8*$!
{{ archiveVersion = 1; classes = {{ }}; objectVersion = 56; objects = {{
{body}
}};
rootObject = {uuid('project')};
}}'''
project=root/'CleanUp.xcodeproj'
project.mkdir(exist_ok=True)
(project/'project.pbxproj').write_text(pbx)
scheme=project/'xcshareddata/xcschemes/CleanUp.xcscheme'
scheme.parent.mkdir(parents=True,exist_ok=True)
scheme.write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3">
 <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
  <BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
   <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uuid('app_target')}" BuildableName="CleanUp.app" BlueprintName="CleanUp" ReferencedContainer="container:CleanUp.xcodeproj"/>
  </BuildActionEntry></BuildActionEntries>
 </BuildAction>
 <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES">
  <Testables><TestableReference skipped="NO"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uuid('test_target')}" BuildableName="CleanUpTests.xctest" BlueprintName="CleanUpTests" ReferencedContainer="container:CleanUp.xcodeproj"/></TestableReference><TestableReference skipped="NO"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uuid('ui_test_target')}" BuildableName="CleanUpUITests.xctest" BlueprintName="CleanUpUITests" ReferencedContainer="container:CleanUp.xcodeproj"/></TestableReference></Testables>
 </TestAction>
 <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uuid('app_target')}" BuildableName="CleanUp.app" BlueprintName="CleanUp" ReferencedContainer="container:CleanUp.xcodeproj"/></BuildableProductRunnable></LaunchAction>
 <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uuid('app_target')}" BuildableName="CleanUp.app" BlueprintName="CleanUp" ReferencedContainer="container:CleanUp.xcodeproj"/></BuildableProductRunnable></ProfileAction>
 <AnalyzeAction buildConfiguration="Debug"/>
 <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>''')
print('Generated',project,'with',len(files),'Swift source files and',len(O),'Xcode objects')
