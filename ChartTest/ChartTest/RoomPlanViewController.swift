//
//  RoomPlanViewController.swift
//  ChartTest
//
//  Created by Carlo on 10/19/26.
//

import UIKit

/// RoomPlan 的楼层选择、户型编辑和信号预览入口页面。
final class RoomPlanViewController: UIViewController {
    /// 本地持久化文件名。
    private static let persistenceFileName = "room-plan-floor-models.json"

    /// 外部传入的楼层模型数组；当前编辑结果会同步回对应数组项。
    private(set) var floorModels: [FloorModel]
    /// 当前选中的楼层索引。
    private var selectedFloorIndex = 0
    /// 当前展示模式：编辑、信号热力图或测试结果。
    private var currentMode = 0

    private let canvasView = CanvasView(frame: .zero)
    private let floorView = FloorView(frame: .zero)
    private let testSignalView = FloorTestSignalView(frame: .zero)
    private let threeDView = RoomPlan3DView(frame: .zero)
    private let thumbnailsScrollView = UIScrollView(frame: .zero)
    private let thumbnailsStack = UIStackView()
    private let modeControl = UISegmentedControl(items: ["编辑", "信号热力", "测试结果", "3D户型"])
    private let contentContainer = UIView()
    private let statusLabel = UILabel()
    private weak var undoButton: UIButton?
    private weak var redoButton: UIButton?
    private weak var zoomOutButton: UIButton?
    private weak var zoomInButton: UIButton?
    private var interactivePopGestureWasEnabled: Bool?

    /// 保留无参数入口，兼容现有导航代码。
    convenience init() {
        self.init(floorModels: Self.loadPersistedFloorModels() ?? [])
    }

    /// 使用外部楼层数组创建 RoomPlan 页面。
    init(floorModels: [FloorModel]) {
        self.floorModels = floorModels
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = UIView()
        view.backgroundColor = .systemGroupedBackground
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "户型图"
        navigationItem.largeTitleDisplayMode = .never
        ensureInitialFloorModel()
        configureViews()
        rebuildThumbnailStrip()
        applySelectedFloor(resetHistory: true)
        updateVisibleMode()
        updateStatus()
        persistFloorModels()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard let popGesture = navigationController?.interactivePopGestureRecognizer else {
            return
        }
        interactivePopGestureWasEnabled = popGesture.isEnabled
        popGesture.isEnabled = false
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        guard let popGesture = navigationController?.interactivePopGestureRecognizer,
              let wasEnabled = interactivePopGestureWasEnabled else {
            return
        }
        popGesture.isEnabled = wasEnabled
        interactivePopGestureWasEnabled = nil
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        canvasView.location()
    }

    /// 供外部重新替换楼层数据并刷新页面。
    func updateFloorModels(_ models: [FloorModel]) {
        floorModels = models
        selectedFloorIndex = 0
        guard isViewLoaded else { return }
        ensureInitialFloorModel()
        rebuildThumbnailStrip()
        applySelectedFloor(resetHistory: true)
        updateStatus()
        persistFloorModels()
    }
}

// MARK: - UI
private extension RoomPlanViewController {
    func ensureInitialFloorModel() {
        if floorModels.isEmpty {
            floorModels = [makeReferenceFloorModel()]
            return
        }

        // 仅迁移旧版本生成的默认户型；用户自定义户型不覆盖。
        if floorModels.count == 1,
           floorModels[0].rooms.count >= 8,
           floorModels[0].rooms.allSatisfy({ room in
               room.roomElements.allSatisfy { $0.type == .wall }
           }) {
            floorModels[0] = makeReferenceFloorModel()
        }
    }

    /// 创建参考户型：中心客餐厅、四个房间、双卫、设备区、储藏区和阳台。
    func makeReferenceFloorModel() -> FloorModel {
        let model = FloorModel()
        let rooms: [([CGPoint], RoomType)] = [
            // 中心客厅，使用 L 形轮廓形成参考图中的公共区域。
            ([
                .init(x: -80, y: -80), .init(x: 130, y: -80),
                .init(x: 130, y: 110), .init(x: 20, y: 110),
                .init(x: 20, y: 60), .init(x: -80, y: 60)
            ], .livingRoom),
            // 餐厅和厨房位于公共区域上方。
            ([
                .init(x: -80, y: -200), .init(x: 40, y: -200),
                .init(x: 40, y: -80), .init(x: -80, y: -80)
            ], .diningRoom),
            ([
                .init(x: 40, y: -200), .init(x: 130, y: -200),
                .init(x: 130, y: -80), .init(x: 40, y: -80)
            ], .Kitchen),
            // 左侧两个卧室。
            ([
                .init(x: -280, y: -80), .init(x: -80, y: -80),
                .init(x: -80, y: 40), .init(x: -280, y: 40)
            ], .mainBedroom),
            ([
                .init(x: -280, y: 40), .init(x: -80, y: 40),
                .init(x: -80, y: 180), .init(x: -280, y: 180)
            ], .spareBedroom),
            // 右侧两个卧室。
            ([
                .init(x: 130, y: -80), .init(x: 280, y: -80),
                .init(x: 280, y: 40), .init(x: 130, y: 40)
            ], .spareBedroom),
            ([
                .init(x: 130, y: 40), .init(x: 280, y: 40),
                .init(x: 280, y: 180), .init(x: 130, y: 180)
            ], .spareBedroom),
            // 右侧上下两个卫生间。
            ([
                .init(x: 280, y: -40), .init(x: 350, y: -40),
                .init(x: 350, y: 50), .init(x: 280, y: 50)
            ], .Bathroom),
            ([
                .init(x: 280, y: 50), .init(x: 350, y: 50),
                .init(x: 350, y: 150), .init(x: 280, y: 150)
            ], .Bathroom),
            // 顶部储藏室和设备平台。
            ([
                .init(x: -180, y: -280), .init(x: -80, y: -280),
                .init(x: -80, y: -200), .init(x: -180, y: -200)
            ], .Hallway),
            ([
                .init(x: 40, y: -280), .init(x: 130, y: -280),
                .init(x: 130, y: -200), .init(x: 40, y: -200)
            ], .Hallway),
            // 底部两个阳台。
            ([
                .init(x: -280, y: 180), .init(x: -80, y: 180),
                .init(x: -80, y: 235), .init(x: -280, y: 235)
            ], .Balcony),
            ([
                .init(x: 130, y: 180), .init(x: 280, y: 180),
                .init(x: 280, y: 235), .init(x: 130, y: 235)
            ], .Balcony)
        ]

        for (points, type) in rooms {
            let room = makeRoom(points: points, type: type, openings: openings(for: type, points: points))
            model.rooms.append(room)
        }

        let router = RouterPoint()
        router.name = "Router"
        router.x = 20
        router.y = 0
        model.routerPoints = [router]
        model.isFinishTest = true
        model.rooms.first?.testRssi = -45
        model.rooms.first?.rssiMac = router.mac
        return model
    }

    func openings(for type: RoomType, points: [CGPoint]) -> [Int: RoomElementType] {
        guard points.count == 4 else {
            return type == .livingRoom ? [5: .door, 0: .window] : [:]
        }
        switch type {
        case .livingRoom:
            return [0: .door, 1: .window, 3: .window]
        case .diningRoom, .Kitchen:
            return [2: .door, 0: .window]
        case .mainBedroom:
            return [0: .door, 3: .window]
        case .spareBedroom:
            return [0: .door, 2: .window]
        case .Bathroom:
            return [0: .door]
        case .Balcony:
            return [0: .door]
        case .Hallway:
            return [0: .door, 1: .window]
        }
    }

    func makeRoom(
        points: [CGPoint],
        type: RoomType,
        openings: [Int: RoomElementType] = [:]
    ) -> RoomModel {
        let room = RoomModel(origin: .zero)
        room.roomElements = points.enumerated().map { index, point in
            let nextPoint = points[(index + 1) % points.count]
            return RoomElement(
                startPoint: point,
                endPoint: nextPoint,
                direction: .top,
                type: openings[index] ?? .wall
            )
        }
        room.roomType = type
        room.updateList()
        return room
    }

    func configureViews() {
        configureThumbnailScrollView()
        configureModeControl()
        configureContentViews()
        configureStatusLabel()

        let toolbar = makeToolbar()
        view.addSubview(thumbnailsScrollView)
        view.addSubview(modeControl)
        view.addSubview(contentContainer)
        view.addSubview(toolbar)
        view.addSubview(statusLabel)

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            thumbnailsScrollView.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
            thumbnailsScrollView.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            thumbnailsScrollView.topAnchor.constraint(equalTo: guide.topAnchor, constant: 8),
            thumbnailsScrollView.heightAnchor.constraint(equalToConstant: 92),

            modeControl.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 12),
            modeControl.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -12),
            modeControl.topAnchor.constraint(equalTo: thumbnailsScrollView.bottomAnchor, constant: 8),
            modeControl.heightAnchor.constraint(equalToConstant: 32),

            contentContainer.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 12),
            contentContainer.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -12),
            contentContainer.topAnchor.constraint(equalTo: modeControl.bottomAnchor, constant: 10),
            contentContainer.bottomAnchor.constraint(equalTo: toolbar.topAnchor, constant: -10),
            contentContainer.heightAnchor.constraint(greaterThanOrEqualToConstant: 240),

            toolbar.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 12),
            toolbar.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -12),
            toolbar.bottomAnchor.constraint(equalTo: statusLabel.topAnchor, constant: -6),
            toolbar.heightAnchor.constraint(equalToConstant: 42),

            statusLabel.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 12),
            statusLabel.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -12),
            statusLabel.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -8),
            statusLabel.heightAnchor.constraint(equalToConstant: 32)
        ])
    }

    func configureThumbnailScrollView() {
        thumbnailsScrollView.translatesAutoresizingMaskIntoConstraints = false
        thumbnailsScrollView.showsHorizontalScrollIndicator = false
        thumbnailsScrollView.alwaysBounceHorizontal = true
        thumbnailsScrollView.contentInset = UIEdgeInsets(top: 4, left: 12, bottom: 4, right: 12)

        thumbnailsStack.axis = .horizontal
        thumbnailsStack.alignment = .fill
        thumbnailsStack.spacing = 8
        thumbnailsStack.translatesAutoresizingMaskIntoConstraints = false
        thumbnailsScrollView.addSubview(thumbnailsStack)

        NSLayoutConstraint.activate([
            thumbnailsStack.leadingAnchor.constraint(equalTo: thumbnailsScrollView.contentLayoutGuide.leadingAnchor),
            thumbnailsStack.trailingAnchor.constraint(equalTo: thumbnailsScrollView.contentLayoutGuide.trailingAnchor),
            thumbnailsStack.topAnchor.constraint(equalTo: thumbnailsScrollView.contentLayoutGuide.topAnchor),
            thumbnailsStack.bottomAnchor.constraint(equalTo: thumbnailsScrollView.contentLayoutGuide.bottomAnchor),
            thumbnailsStack.heightAnchor.constraint(equalTo: thumbnailsScrollView.frameLayoutGuide.heightAnchor, constant: -8)
        ])
    }

    func configureModeControl() {
        modeControl.selectedSegmentIndex = currentMode
        modeControl.translatesAutoresizingMaskIntoConstraints = false
        modeControl.addTarget(self, action: #selector(modeChanged(_:)), for: .valueChanged)
    }

    func configureContentViews() {
        contentContainer.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.backgroundColor = .secondarySystemGroupedBackground
        contentContainer.layer.cornerRadius = 12
        contentContainer.layer.masksToBounds = true

        [canvasView, floorView, testSignalView, threeDView].forEach { contentView in
            contentView.translatesAutoresizingMaskIntoConstraints = false
            contentContainer.addSubview(contentView)
            NSLayoutConstraint.activate([
                contentView.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
                contentView.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
                contentView.topAnchor.constraint(equalTo: contentContainer.topAnchor),
                contentView.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor)
            ])
        }
        canvasView.canvasViewDelegate = self
    }

    func configureStatusLabel() {
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.font = .preferredFont(forTextStyle: .footnote)
        statusLabel.textColor = .secondaryLabel
        statusLabel.numberOfLines = 2
    }

    func makeToolbar() -> UIStackView {
        let buttons: [(String, Selector)] = [
            ("plus", #selector(addRoom)),
            ("trash", #selector(deleteSelectedRoom)),
            ("minus.magnifyingglass", #selector(zoomOut)),
            ("plus.magnifyingglass", #selector(zoomIn)),
            ("arrow.uturn.backward", #selector(undo)),
            ("arrow.uturn.forward", #selector(redo)),
            ("scope", #selector(centerCanvas)),
            ("trash.slash", #selector(resetFloor))
        ]
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .fill
        stack.distribution = .fillEqually
        stack.spacing = 3
        stack.translatesAutoresizingMaskIntoConstraints = false

        for (imageName, action) in buttons {
            var configuration = UIButton.Configuration.tinted()
            configuration.image = UIImage(systemName: imageName)
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 3, leading: 2, bottom: 3, trailing: 2)
            let button = UIButton(configuration: configuration)
            button.titleLabel?.font = .preferredFont(forTextStyle: .caption2)
            button.addTarget(self, action: action, for: .touchUpInside)
            switch imageName {
            case "arrow.uturn.backward":
                undoButton = button
            case "arrow.uturn.forward":
                redoButton = button
            case "minus.magnifyingglass":
                zoomOutButton = button
            case "plus.magnifyingglass":
                zoomInButton = button
            default:
                break
            }
            stack.addArrangedSubview(button)
        }
        return stack
    }

    func rebuildThumbnailStrip() {
        thumbnailsStack.arrangedSubviews.forEach {
            thumbnailsStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        for (index, model) in floorModels.enumerated() {
            let item = RoomPlanThumbnailItemView(index: index, model: model)
            item.isSelected = index == selectedFloorIndex
            item.isUserInteractionEnabled = true
            item.addTarget(self, action: #selector(thumbnailTapped(_:)), for: .touchUpInside)
            item.onDelete = { [weak self] index in
                self?.deleteFloor(at: index)
            }
            thumbnailsStack.addArrangedSubview(item)
        }

        let addButton = UIButton(type: .system)
        addButton.translatesAutoresizingMaskIntoConstraints = false
        addButton.configuration = .tinted()
        addButton.setImage(UIImage(systemName: "plus"), for: .normal)
        addButton.setTitle("新建", for: .normal)
        addButton.titleLabel?.font = .preferredFont(forTextStyle: .caption2)
        addButton.addTarget(self, action: #selector(addFloorModel), for: .touchUpInside)
        addButton.accessibilityLabel = "新建户型"
        thumbnailsStack.addArrangedSubview(addButton)
        NSLayoutConstraint.activate([
            addButton.widthAnchor.constraint(equalToConstant: 78),
            addButton.heightAnchor.constraint(equalToConstant: 84)
        ])
    }

    func applySelectedFloor(resetHistory: Bool) {
        guard floorModels.indices.contains(selectedFloorIndex),
              let model = floorModels[selectedFloorIndex].copy() else {
            return
        }
        if resetHistory {
            canvasView.currentHistoryFloor = model.copy()
        }
        canvasView.floorModel = model
        refreshPreviewViews()
        updateVisibleMode()
        updateStatus()
    }

    func refreshPreviewViews() {
        guard let model = canvasView.floorModel else { return }
        floorView.floorModel = model.copy()
        floorView.showSigal = true
        testSignalView.floorModel = model.copy()
        testSignalView.showPerson = true
        threeDView.floorModel = model.copy()
        floorView.setNeedsDisplay()
        testSignalView.setNeedsDisplay()
    }

    func updateVisibleMode() {
        canvasView.isHidden = currentMode != 0
        floorView.isHidden = currentMode != 1
        testSignalView.isHidden = currentMode != 2
        threeDView.isHidden = currentMode != 3
    }

    func updateStatus() {
        guard let model = canvasView.floorModel else {
            statusLabel.text = nil
            return
        }
        statusLabel.text = "第 \(selectedFloorIndex + 1) 个户型  ·  房间 \(model.rooms.count) 个  ·  路由器 \(model.routerPoints.count) 个\n"
            + "缩放比例：\(String(format: "%.2f", model.scale)) 米/pt"
        updateControlButtonState()
    }

    /// 根据历史链和缩放档位更新操作按钮的可用状态。
    func updateControlButtonState() {
        guard let model = canvasView.floorModel else {
            undoButton?.isEnabled = false
            redoButton?.isEnabled = false
            zoomOutButton?.isEnabled = false
            zoomInButton?.isEnabled = false
            return
        }

        undoButton?.isEnabled = canvasView.currentHistoryFloor?.preHistoryFloor != nil
        redoButton?.isEnabled = canvasView.currentHistoryFloor?.nextHistoryFloor != nil

        let nearestScaleIndex = model.scales.enumerated().min { left, right in
            abs(left.element - model.scale) < abs(right.element - model.scale)
        }?.offset ?? 0
        zoomOutButton?.isEnabled = nearestScaleIndex > 0
        zoomInButton?.isEnabled = nearestScaleIndex < model.scales.count - 1
    }

    /// 将当前楼层数组编码到 Documents 目录。
    func persistFloorModels() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(floorModels),
              let fileURL = Self.persistenceFileURL else {
            return
        }
        do {
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("RoomPlan floor persistence failed: \(error)")
        }
    }
}

// MARK: - Actions
private extension RoomPlanViewController {
    @objc func thumbnailTapped(_ sender: RoomPlanThumbnailItemView) {
        if currentMode == 2 {
            syncTestSignalModelToCanvas()
        }
        selectedFloorIndex = sender.index
        rebuildThumbnailStrip()
        applySelectedFloor(resetHistory: true)
    }

    @objc func addFloorModel() {
        let model = makeReferenceFloorModel()
        floorModels.append(model)
        selectedFloorIndex = floorModels.count - 1
        currentMode = 0
        modeControl.selectedSegmentIndex = currentMode
        rebuildThumbnailStrip()
        applySelectedFloor(resetHistory: true)
        canvasView.location()
        persistFloorModels()
    }

    func deleteFloor(at index: Int) {
        guard floorModels.indices.contains(index), floorModels.count > 1 else {
            return
        }
        if currentMode == 2, index == selectedFloorIndex {
            syncTestSignalModelToCanvas()
        }

        floorModels.remove(at: index)
        if index < selectedFloorIndex {
            selectedFloorIndex -= 1
        } else if selectedFloorIndex >= floorModels.count {
            selectedFloorIndex = floorModels.count - 1
        }
        currentMode = 0
        modeControl.selectedSegmentIndex = currentMode
        rebuildThumbnailStrip()
        applySelectedFloor(resetHistory: true)
        persistFloorModels()
    }

    @objc func modeChanged(_ sender: UISegmentedControl) {
        if currentMode == 2 {
            syncTestSignalModelToCanvas()
        }
        currentMode = sender.selectedSegmentIndex
        updateVisibleMode()
    }

    @objc func addRoom() {
        canvasView.floorModel?.addRoom()
        commitCurrentFloorChange()
    }

    @objc func deleteSelectedRoom() {
        guard let model = canvasView.floorModel, let editingRoom = model.editingRoom else {
            return
        }
        model.rooms.removeAll { $0 == editingRoom }
        commitCurrentFloorChange()
    }

    @objc func zoomOut() {
        canvasView.floorModel?.zoomOut()
        commitCurrentFloorChange()
    }

    @objc func zoomIn() {
        canvasView.floorModel?.zoomIn()
        commitCurrentFloorChange()
    }

    @objc func undo() {
        canvasView.historyBackword()
    }

    @objc func redo() {
        canvasView.historyForward()
    }

    @objc func centerCanvas() {
        canvasView.location()
    }

    @objc func resetFloor() {
        let alert = UIAlertController(
            title: "清空当前户型",
            message: "确定删除当前楼层的所有房间吗？",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        alert.addAction(UIAlertAction(title: "清空", style: .destructive) { [weak self] _ in
            guard let self else { return }
            self.canvasView.floorModel?.clear()
            self.commitCurrentFloorChange()
        })
        present(alert, animated: true)
    }

    func commitCurrentFloorChange() {
        canvasView.scaleplateView.scale = canvasView.floorModel?.scale ?? canvasView.scaleplateView.scale
        canvasView.refreshLayer()
        canvasView.floorDidUpdate()
        refreshPreviewViews()
        rebuildThumbnailStrip()
        updateStatus()
    }

    func syncTestSignalModelToCanvas() {
        guard let signalModel = testSignalView.floorModel?.copy() else { return }
        canvasView.floorModel = signalModel
        commitCurrentFloorChange()
    }

    func synchronizeExternalFloorModel(with floor: FloorModel) {
        guard floorModels.indices.contains(selectedFloorIndex) else { return }
        let target = floorModels[selectedFloorIndex]
        target.scale = floor.scale
        target.rooms = floor.rooms
        target.routerPoints = floor.routerPoints
        target.offset = floor.offset
        target.isFinishTest = floor.isFinishTest
        target.mac = floor.mac
        persistFloorModels()
    }
}

// MARK: - Local persistence
private extension RoomPlanViewController {
    static var persistenceFileURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent(persistenceFileName, isDirectory: false)
    }

    static func loadPersistedFloorModels() -> [FloorModel]? {
        guard let fileURL = persistenceFileURL,
              let data = try? Data(contentsOf: fileURL),
              let models = try? JSONDecoder().decode([FloorModel].self, from: data) else {
            return nil
        }
        return models
    }
}

// MARK: - CanvasViewDelegate
extension RoomPlanViewController: CanvasViewDelegate {
    func canvasView(view: CanvasView, didUpdate HistoryFloor: FloorModel?) {
        guard let floor = HistoryFloor, floorModels.indices.contains(selectedFloorIndex) else {
            return
        }
        synchronizeExternalFloorModel(with: floor)
        refreshPreviewViews()
        rebuildThumbnailStrip()
        updateStatus()
    }
}

/// 顶部楼层缩略图的可点击容器。
private final class RoomPlanThumbnailItemView: UIControl {
    let index: Int
    var onDelete: ((Int) -> Void)?
    private let preview: FloorThumbnailView
    private let titleLabel = UILabel()
    private let deleteButton = UIButton(type: .system)

    init(index: Int, model: FloorModel) {
        self.index = index
        self.preview = FloorThumbnailView(frame: .zero)
        super.init(frame: .zero)

        translatesAutoresizingMaskIntoConstraints = false
        preview.translatesAutoresizingMaskIntoConstraints = false
        preview.isUserInteractionEnabled = false
        preview.frame = CGRect(x: 0, y: 0, width: 78, height: 62)
        preview.floorModel = model.copy()

        titleLabel.text = "户型 \(index + 1)"
        titleLabel.font = .preferredFont(forTextStyle: .caption2)
        titleLabel.textAlignment = .center
        titleLabel.textColor = .secondaryLabel
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        deleteButton.translatesAutoresizingMaskIntoConstraints = false
        deleteButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        deleteButton.tintColor = .systemRed
        deleteButton.accessibilityLabel = "删除户型 \(index + 1)"
        deleteButton.addTarget(self, action: #selector(deleteButtonTapped), for: .touchUpInside)

        addSubview(preview)
        addSubview(titleLabel)
        addSubview(deleteButton)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 78),
            heightAnchor.constraint(equalToConstant: 84),
            preview.leadingAnchor.constraint(equalTo: leadingAnchor),
            preview.trailingAnchor.constraint(equalTo: trailingAnchor),
            preview.topAnchor.constraint(equalTo: topAnchor),
            preview.heightAnchor.constraint(equalToConstant: 62),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor),
            titleLabel.topAnchor.constraint(equalTo: preview.bottomAnchor, constant: 2),
            titleLabel.bottomAnchor.constraint(equalTo: bottomAnchor),
            deleteButton.topAnchor.constraint(equalTo: topAnchor, constant: 1),
            deleteButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -1),
            deleteButton.widthAnchor.constraint(equalToConstant: 22),
            deleteButton.heightAnchor.constraint(equalToConstant: 22)
        ])

        layer.cornerRadius = 8
        layer.borderWidth = 1
        layer.borderColor = UIColor.separator.cgColor
        backgroundColor = .secondarySystemBackground
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isSelected: Bool {
        didSet {
            layer.borderColor = isSelected ? tintColor.cgColor : UIColor.separator.cgColor
            layer.borderWidth = isSelected ? 2 : 1
            backgroundColor = isSelected ? tintColor.withAlphaComponent(0.12) : .secondarySystemBackground
        }
    }

    @objc private func deleteButtonTapped() {
        onDelete?(index)
    }
}
