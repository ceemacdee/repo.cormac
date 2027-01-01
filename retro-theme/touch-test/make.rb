# ruby make.rb: writes Taps.xcodeproj, which builds the app and touches it with Apple's own test tool.
# Kept ready-made in the repo because GitHub's iOS 27 machine can't install anything. Needs the xcodeproj gem.
require 'xcodeproj'
Dir.chdir(__dir__)
project = Xcodeproj::Project.new('Taps.xcodeproj')
shared = project.main_group.new_file('../widget/Layout.swift') # the app, the widget and the tests all use it
app = project.new_target(:application, 'Retro', :ios, '16.0', nil, :swift)
taps = project.new_target(:ui_test_bundle, 'Taps', :ios, '16.0', nil, :swift)
taps.add_dependency(app)
icons = project.new_target(:app_extension, 'RetroIcons', :ios, '27.0', nil, :swift)
app.add_dependency(icons)
inside = app.new_copy_files_build_phase('Embed the widget')
inside.symbol_dst_subfolder_spec = :plug_ins
inside.add_file_reference(icons.product_reference, true)
icons.add_file_references([project.main_group.new_file('../widget/Icons.swift'), shared])
{ 'parts/icons' => 'folder', 'parts/layout.json' => 'text.json' }.each do |path, type|
  file = project.main_group.new_file(path)
  file.last_known_file_type = type
  icons.resources_build_phase.add_file_reference(file)
end
app.add_file_references(%w[../app/App.swift ../app/Setup.swift ../app/Home.swift].map { |f| project.main_group.new_file(f) } + [shared])
taps.add_file_references([project.main_group.new_file('Taps.swift'), shared])
%w[parts/web parts/setup].each do |folder|
  file = project.main_group.new_file(folder)
  file.last_known_file_type = 'folder'
  app.resources_build_phase.add_file_reference(file)
end
[app, taps, icons].each { |t| t.frameworks_build_phase.clear } # Swift links what it imports; the gem's own entry names an old SDK
project.frameworks_group.clear
both = { 'SWIFT_VERSION' => '5.0', 'CODE_SIGNING_ALLOWED' => 'NO', 'TARGETED_DEVICE_FAMILY' => '1' }
app.build_configurations.each do |c|
  c.build_settings.merge!(both, 'INFOPLIST_FILE' => 'parts/Info.plist', 'GENERATE_INFOPLIST_FILE' => 'NO', 'PRODUCT_BUNDLE_IDENTIFIER' => 'retro.theme.ios6', 'PRODUCT_NAME' => 'Retro')
  c.build_settings.delete('ASSETCATALOG_COMPILER_APPICON_NAME'); c.build_settings.delete('ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME')
end
taps.build_configurations.each do |c|
  c.build_settings.merge!(both, 'GENERATE_INFOPLIST_FILE' => 'YES', 'PRODUCT_BUNDLE_IDENTIFIER' => 'retro.theme.taps', 'PRODUCT_NAME' => 'Taps', 'TEST_TARGET_NAME' => 'Retro')
end
icons.build_configurations.each do |c|
  c.build_settings.merge!(both, 'INFOPLIST_FILE' => '../widget/Info.plist', 'GENERATE_INFOPLIST_FILE' => 'NO', 'PRODUCT_BUNDLE_IDENTIFIER' => 'retro.theme.ios6.icons', 'PRODUCT_NAME' => 'RetroIcons', 'SKIP_INSTALL' => 'YES', 'APPLICATION_EXTENSION_API_ONLY' => 'YES')
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(app)
scheme.add_test_target(taps)
scheme.set_launch_target(app)
scheme.save_as('Taps.xcodeproj', 'Taps', true)
File.chmod(0o644, 'Taps.xcodeproj/project.pbxproj')
