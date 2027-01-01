# ruby make.rb: writes Taps.xcodeproj, which builds the app and touches it with Apple's own test tool.
# Kept ready-made in the repo because GitHub's iOS 27 machine can't install anything. Needs the xcodeproj gem.
require 'xcodeproj'
Dir.chdir(__dir__)
project = Xcodeproj::Project.new('Taps.xcodeproj')
app = project.new_target(:application, 'Retro', :ios, '16.0', nil, :swift)
taps = project.new_target(:ui_test_bundle, 'Taps', :ios, '16.0', nil, :swift)
taps.add_dependency(app)
app.add_file_references(%w[../app/App.swift ../app/Setup.swift].map { |f| project.main_group.new_file(f) })
taps.add_file_references([project.main_group.new_file('../app/test/taps/Taps.swift')])
%w[parts/web parts/setup].each do |folder|
  file = project.main_group.new_file(folder)
  file.last_known_file_type = 'folder'
  app.resources_build_phase.add_file_reference(file)
end
[app, taps].each { |t| t.frameworks_build_phase.clear } # Swift links what it imports; the gem's own entry names an old SDK
project.frameworks_group.clear
both = { 'SWIFT_VERSION' => '5.0', 'CODE_SIGNING_ALLOWED' => 'NO', 'TARGETED_DEVICE_FAMILY' => '1' }
app.build_configurations.each do |c|
  c.build_settings.merge!(both, 'INFOPLIST_FILE' => 'parts/Info.plist', 'GENERATE_INFOPLIST_FILE' => 'NO', 'PRODUCT_BUNDLE_IDENTIFIER' => 'retro.theme.ios6', 'PRODUCT_NAME' => 'Retro')
  c.build_settings.delete('ASSETCATALOG_COMPILER_APPICON_NAME'); c.build_settings.delete('ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME')
end
taps.build_configurations.each do |c|
  c.build_settings.merge!(both, 'GENERATE_INFOPLIST_FILE' => 'YES', 'PRODUCT_BUNDLE_IDENTIFIER' => 'retro.theme.taps', 'PRODUCT_NAME' => 'Taps', 'TEST_TARGET_NAME' => 'Retro')
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(app)
scheme.add_test_target(taps)
scheme.set_launch_target(app)
scheme.save_as('Taps.xcodeproj', 'Taps', true)
File.chmod(0o644, 'Taps.xcodeproj/project.pbxproj')
