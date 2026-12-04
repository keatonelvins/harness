# Soft-Deprecated SwiftUI APIs

Baseline: iOS/macOS/tvOS/watchOS/visionOS 27.0 (`deprecated: 100000.0`). All entries apply to all 5 platforms unless noted.

## Types & Protocols
- `NavigationView`, `NavigationViewStyle`, `DefaultNavigationViewStyle`, `DoubleColumnNavigationViewStyle`, `ColumnNavigationViewStyle`, `StackNavigationViewStyle` (+ `.automatic`/`.columns`/`.stack`, `View.navigationViewStyle(_:)`) → `NavigationStack` or `NavigationSplitView`
- `ActionSheet` → `View.confirmationDialog(_:isPresented:titleVisibility:presenting:actions:)`
- `Alert` → `View.alert(_:isPresented:presenting:actions:)`
- `ContextMenu` → `contextMenu(menuItems:)`
- `MenuButton` (+ `MenuButton.init(_:content:)`) → `Menu`
- `MenuButtonStyle`, `DefaultMenuButtonStyle`, `View.menuButtonStyle(_:)` → `MenuStyle` / `.menuStyle(.automatic)`
- `BorderedButtonMenuStyle` → `.menuStyle(.button)` + `.buttonStyle(.bordered)`
- `BorderlessButtonMenuStyle`, `MenuStyle.borderlessButton` → `.menuStyle(.button)` + `.buttonStyle(.borderless)`
- `PullDownMenuButtonStyle` (iOS, macOS, visionOS) → `.menuStyle(.button)` + `.buttonStyle(.bordered)` (via `BorderedButtonMenuStyle`)
- `BorderlessPullDownMenuButtonStyle`, `BorderlessButtonMenuButtonStyle` (iOS, macOS, visionOS) → `.menuStyle(.button)` + `.buttonStyle(.borderless)` (via `BorderlessButtonMenuStyle`)
- `PopUpButtonPickerStyle` → `.menu` picker style
- `CarouselTabViewStyle` → `VerticalTabViewStyle`
- `RotationGesture` → `RotateGesture`
- `MagnificationGesture` → `MagnifyGesture`
- `PresentationMode`, `EnvironmentValues.presentationMode` → `EnvironmentValues.isPresented` or `EnvironmentValues.dismiss`
- `ContentSizeCategory`, `EnvironmentValues.sizeCategory` → `DynamicTypeSize`, `EnvironmentValues.dynamicTypeSize`
- `ControlActiveState`, `EnvironmentValues.controlActiveState` → `EnvironmentValues.appearsActive`
- `AnimatableModifier` (protocol) → `Animatable` directly

## Initializers
- `TextField(_:text:onEditingChanged:onCommit:)` / `onEditingChanged:` / `onCommit:` & `TextField(_:value:formatter:onEditingChanged:onCommit:)` / `onEditingChanged:` / `onCommit:` (`LocalizedStringKey` & `StringProtocol`) → omit `onCommit:`/`onEditingChanged:`; use `View.onSubmit(of:_:)` and `@FocusState` + `View.focused(_:equals:)`
- `SecureField(_:text:onCommit:)` (`LocalizedStringKey` & `StringProtocol`) → `SecureField(_:text:)` + `View.onSubmit(of:_:)`
- `TabView(selection:content:)` (`@ViewBuilder`) → `TabContentBuilder`-based `TabView` initializers (`Tab(...)`)
- `Slider(value:in:[step:]onEditingChanged:[minimumValueLabel:maximumValueLabel:]label:)` → move `label:` before `onEditingChanged:`
- `Stepper(onIncrement:onDecrement:onEditingChanged:label:)` & `Stepper(value:[in:]step:onEditingChanged:label:)` → move `label:` before `onIncrement:` / `onEditingChanged:`
- `Section(header:footer:content:)` / `(header:content:)` / `(footer:content:)` → `Section(content:header:footer:)`
- `GroupBox(label:content:)` → `GroupBox(content:label:)`
- `Picker(selection:label:content:)` → `Picker(selection:content:label:)`
- `ScrollView(_:showsIndicators:content:)` → `ScrollView(_:content:)` + `.scrollIndicators(_:)`
- `NavigationLink(_:destination:)` / `(destination:label:)` → pass closure for `destination:` (or value-based `NavigationLink(value:label:)`)
- `NavigationLink(destinationName:[isActive:|tag:selection:]label:)` → `NavigationLink(value:label:)`
- `LinearProgressViewStyle(tint:)`, `CircularProgressViewStyle(tint:)`, `BorderedButtonStyle(tint:)`, `LinearGaugeStyle(tint:)` (`Color`/`Gradient`), `SwitchToggleStyle(tint:)` → `View.tint(_:)`
- `InsetListStyle(alternatesRowBackgrounds:)`, `BorderedListStyle(alternatesRowBackgrounds:)`, `InsetTableStyle(alternatesRowBackgrounds:)`, `BorderedTableStyle(alternatesRowBackgrounds:)`, `ListStyle.inset(alternatesRowBackgrounds:)`, `ListStyle.bordered(alternatesRowBackgrounds:)` → `.inset` / `.bordered` style + `.alternatingRowBackgrounds()`
- `ToolbarItem(id:placement:showsByDefault:content:)` → `CustomizableToolbarContent.defaultCustomization(_:options:)` with `.hidden`
- `Color(_ color: UIColor)` (iOS, tvOS, watchOS, visionOS) → `Color(uiColor:)`
- `Color(_ cgColor: CGColor)` → `Color(cgColor:)`
- `Color(_ color: NSColor)` (macOS) → `Color(nsColor:)`
- `PasteButton(supportedContentTypes:validator:payloadAction:)` → soft-deprecated (no inline replacement in header)
- `PasteButton(supportedTypes: [String], payloadAction:)` → pass `[UTType]` as `supportedContentTypes:`
- `SpatialTapGesture(count:coordinateSpace: CoordinateSpace)` → overload accepting `CoordinateSpaceProtocol`

## Modifiers, Methods, Properties & Subscripts
- `View.accessibility(...)` & `ModifiedContent.accessibility(...)` (`value:`, `hidden:`, `label:`, `hint:`, `inputLabels:`, `identifier:`, `sortPriority:`, `activationPoint:`, `addTraits:`, `removeTraits:`) → `accessibilityValue(_:)`, `accessibilityHidden(_:)`, `accessibilityLabel(_:)`, `accessibilityHint(_:)`, `accessibilityInputLabels(_:)`, `accessibilityIdentifier(_:)`, `accessibilitySortPriority(_:)`, `accessibilityActivationPoint(_:)`, `accessibilityAddTraits(_:)`, `accessibilityRemoveTraits(_:)`
- `View.actionSheet(isPresented:|item:content:)` → `confirmationDialog(_:isPresented:titleVisibility:presenting:actions:)`
- `View.alert(isPresented:|item:content:)` → `alert(_:isPresented:presenting:actions:)`
- `View.contextMenu(_ contextMenu:)` → `contextMenu(menuItems:)`
- `View.foregroundColor(_:)`, `Text.foregroundColor(_:)` → `foregroundStyle(_:)`
- `View.accentColor(_:)` → asset catalog accent color or `View.tint(_:)`
- `View.overlay(_:alignment:)`, `View.background(_:alignment:)` (non-closure) → `overlay(alignment:content:)`, `background(alignment:content:)`
- `View.mask(_:)` (non-closure) → `mask(alignment:_:)` (`@ViewBuilder`)
- `View.edgesIgnoringSafeArea(_:)` → `ignoresSafeArea(_:edges:)`
- `View.cornerRadius(_:antialiased:)` → `clipShape(_:)` or shape `.fill(...)`
- `View.colorScheme(_:)` → `preferredColorScheme(_:)`
- `View.listRowPlatterColor(_:)` → `listItemTint(_:)`
- `View.statusBar(hidden:)` → `statusBarHidden(_:)` → `toolbarVisibility(_:for: .statusBar)`
- `View.toolbarBackground(_ visibility:, for:)` → `toolbarBackgroundVisibility(_:for:)`
- `View.toolbar(_ visibility:, for:)` → `toolbarVisibility(_:for:)`
- `View.navigationBarHidden(_:)` → `toolbar(.hidden)` / `toolbarVisibility(.hidden, for: .navigationBar)`
- `View.navigationBarTitle(_:)` / `(_:displayMode:)` → `navigationTitle(_:)` (+ `navigationBarTitleDisplayMode(_:)`)
- `View.navigationBarItems(leading:trailing:)` / `(leading:)` / `(trailing:)` (iOS, macOS, tvOS, visionOS) → `toolbar(_:)` with `.topBarLeading` / `.topBarTrailing`
- `ToolbarItemPlacement.navigationBarLeading`, `.navigationBarTrailing` → `.topBarLeading`, `.topBarTrailing`
- `View.searchable(text:placement:prompt:suggestions:)` → `searchable(...)` + `searchSuggestions(_:)`
- `View.tabItem(_:)` → `Tab(title:image:value:content:)`
- `View.autocapitalization(_:)` (iOS, tvOS, visionOS) → `textInputAutocapitalization(_:)`
- `View.disableAutocorrection(_:)`, `EnvironmentValues.disableAutocorrection` → `autocorrectionDisabled(_:)`, `EnvironmentValues.autocorrectionDisabled`
- `View.coordinateSpace(name:)` → `coordinateSpace(_:)`
- `View.onContinuousHover(coordinateSpace: CoordinateSpace, perform:)`, `View.onTapGesture(count:coordinateSpace: CoordinateSpace, perform:)`, `GeometryProxy.frame(in: CoordinateSpace)` → overloads accepting `CoordinateSpaceProtocol`
- `View.onLongPressGesture(minimumDuration:[maximumDistance:]pressing:perform:)` → `onLongPressGesture(minimumDuration:[maximumDistance:]perform:onPressingChanged:)`
- `View.dropDestination(for:action:isTargeted:)` (`([T], CGPoint) -> Bool`) → `dropDestination(for:isEnabled:action:)` with `DropSession`
- `DropInfo.hasItemsConforming(to: [String])`, `DynamicViewContent.onInsert(of: [String], perform:)`, `View.onPasteCommand(of: [String], perform:)` → `[UTType]` (`supportedContentTypes:`)
- `Font.system(_ style:design:)` → `Font.system(_:design:weight:)`
- `Font.system(size:weight:design:)` (legacy overload) → current `Font.system(size:weight:design:)`
- `Section.collapsible(_:)` (macOS, tvOS, watchOS) → standard `Section` initializer (non-collapsible by default macOS 14+)
- `Color.cgColor` → `resolve(in:)`
- `SurroundingsEffect.systemDark` (macOS, visionOS) → `.dark`
- `TabViewCustomization.resetSectionOrder(for:)` → `section` subscript + `resetTabOrder`
- `TabViewCustomization.subscript(sectionID:)` → `section` subscript + `tabOrder`
- `TabViewCustomization.subscript(sidebarVisibility:)` → `tab` subscript + `sidebarVisibility`
