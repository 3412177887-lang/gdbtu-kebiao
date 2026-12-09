#!/usr/bin/env ruby
# Integrates the WidgetKit extension (native/ios/GdbtuKebiaoWidgets) into the
# Flutter-generated Xcode project. Must run AFTER `flutter create` and
# `node scripts/prepare_native.mjs`.
require 'xcodeproj'
require 'fileutils'

ROOT = File.expand_path('..', __dir__)
IOS  = File.join(ROOT, 'ios')
EXT  = 'GdbtuKebiaoWidgets'
APP_GROUP = 'group.fun.arousx.gdbtukebiao'
SWIFT_SRC = File.join(ROOT, 'native', 'ios', EXT, "#{EXT}.swift")
EXT_DIR   = File.join(IOS, EXT)
PROJ      = File.join(IOS, 'Runner.xcodeproj')

abort("Xcode project not found at #{PROJ}") unless File.exist?(PROJ)
abort("Widget swift source not found at #{SWIFT_SRC}") unless File.exist?(SWIFT_SRC)

project = Xcodeproj::Project.open(PROJ)
runner  = project.targets.find { |t| t.name == 'Runner' }
abort('Runner target not found') unless runner
if project.targets.any? { |t| t.name == EXT }
  puts "[widget] target #{EXT} already present, nothing to do"
  exit 0
end

app_id = runner.build_configurations.first.build_settings['PRODUCT_BUNDLE_IDENTIFIER']
app_id = 'fun.arousx.gdbtuKebiao' if app_id.nil? || app_id.empty?
ext_id = "#{app_id}.#{EXT}"
puts "[widget] app bundle id = #{app_id}"
puts "[widget] ext bundle id = #{ext_id}"
puts "[widget] app group      = #{APP_GROUP}"

FileUtils.mkdir_p(EXT_DIR)
FileUtils.cp(SWIFT_SRC, File.join(EXT_DIR, "#{EXT}.swift"))

plist = []
plist << '<?xml version="1.0" encoding="UTF-8"?>'
plist << '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
plist << '<plist version="1.0">'
plist << '<dict>'
plist << "\t<key>CFBundleDevelopmentRegion</key><string>zh_CN</string>"
plist << "\t<key>CFBundleDisplayName</key><string>GClass 课刻</string>"
plist << "\t<key>CFBundleExecutable</key><string>$(EXECUTABLE_NAME)</string>"
plist << "\t<key>CFBundleIdentifier</key><string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>"
plist << "\t<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>"
plist << "\t<key>CFBundleName</key><string>$(PRODUCT_NAME)</string>"
plist << "\t<key>CFBundlePackageType</key><string>XPC!</string>"
plist << "\t<key>CFBundleShortVersionString</key><string>1.0.2</string>"
plist << "\t<key>CFBundleVersion</key><string>1</string>"
plist << "\t<key>NSExtension</key>"
plist << "\t<dict>"
plist << "\t\t<key>NSExtensionPointIdentifier</key><string>com.apple.widgetkit-extension</string>"
plist << "\t</dict>"
plist << '</dict>'
plist << '</plist>'
File.write(File.join(EXT_DIR, 'Info.plist'), plist.join("\n") + "\n")

ent = []
ent << '<?xml version="1.0" encoding="UTF-8"?>'
ent << '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
ent << '<plist version="1.0">'
ent << '<dict>'
ent << "\t<key>com.apple.security.application-groups</key>"
ent << "\t<array>"
ent << "\t\t<string>#{APP_GROUP}</string>"
ent << "\t</array>"
ent << '</dict>'
ent << '</plist>'
ent_body = ent.join("\n") + "\n"

File.write(File.join(EXT_DIR, "#{EXT}.entitlements"), ent_body)
FileUtils.mkdir_p(File.join(IOS, 'Runner'))
File.write(File.join(IOS, 'Runner', 'Runner.entitlements'), ent_body)

group = project.main_group.find_subpath(EXT, true)
group.name = EXT
group.path = EXT
swift_ref = group.new_reference(File.join(EXT_DIR, "#{EXT}.swift"))
group.new_reference(File.join(EXT_DIR, 'Info.plist'))
group.new_reference(File.join(EXT_DIR, "#{EXT}.entitlements"))

ext = project.new_target(:app_extension, EXT, :ios, '17.0')
ext.add_file_references([swift_ref])
ext.product_reference.name = "#{EXT}.appex"

ext.build_configurations.each do |config|
  bs = config.build_settings
  bs['PRODUCT_NAME'] = '$(TARGET_NAME)'
  bs['PRODUCT_BUNDLE_IDENTIFIER'] = ext_id
  bs['INFOPLIST_FILE'] = "#{EXT}/Info.plist"
  bs['CODE_SIGN_ENTITLEMENTS'] = "#{EXT}/#{EXT}.entitlements"
  bs['SWIFT_VERSION'] = '5.0'
  bs['TARGETED_DEVICE_FAMILY'] = '1,2'
  bs['SKIP_INSTALL'] = 'YES'
  bs['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
  bs['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  bs['GENERATE_INFOPLIST_FILE'] = 'NO'
  bs['CODE_SIGN_STYLE'] = 'Automatic'
  bs['CURRENT_PROJECT_VERSION'] = '1'
  bs['MARKETING_VERSION'] = '1.0.2'
  bs['ENABLE_USER_SCRIPT_SANDBOXING'] = 'NO'
  bs['SWIFT_OPTIMIZATION_LEVEL'] = '-O' if config.name == 'Release'
  bs['LD_RUNPATH_SEARCH_PATHS'] = '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks'
end

runner.build_configurations.each do |config|
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
end

runner.add_dependency(ext)

# NOTE: deliberately NO "Embed App Extensions" copy phase.
# Xcode 15/16 fuses a copy-files phase with Flutter's always-run "Thin Binary"
# script phase, which produces a dependency cycle ("Cycle inside Runner").
# The built .appex is instead injected into Runner.app/PlugIns at packaging time.
puts '[widget] appex will be embedded at packaging time (no copy phase)'

project.save
puts "[widget] saved project: targets = #{project.targets.map(&:name).join(', ')}"
puts '[widget] extension deployment target = 17.0'
