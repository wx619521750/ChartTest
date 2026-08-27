//
//  LineChartView.swift
//  ChartTest
//
//  Created by Carlo on 1/13/26.
//

import UIKit

@objc protocol LineChartViewDelegate:NSObjectProtocol{
    //日历模式变更回调
    @objc optional func lineChartViewDateModeChanged(chartView:LineChartView,mode:DateMode)
    //显示窗口最大最小X值回调
    @objc optional func lineChartViewXRangeChanged(chartView:LineChartView,min:Double,max:Double)
    //用户拖动、缩放或惯性滑动后的显示窗口回调
    @objc optional func lineChartViewXRangeChangedByUserInteraction(chartView:LineChartView,min:Double,max:Double)
    //显示窗口最大最小Y值回调
    @objc optional func lineChartViewYRangeChanged(chartView:LineChartView,min:Double,max:Double)
    //回调横向线段 Y 值，同时传入当前标签配置的颜色和字体
    @objc optional func lineChartViewHLineFormatAttributeStr(chartView:LineChartView,y:Double,color:UIColor,font:UIFont)->NSAttributedString
    //回调右侧最值标签 Y 值，同时传入当前标签配置的颜色和字体
    @objc optional func lineChartViewRightAxisDataMaxMinFormatStr(chartView:LineChartView,min:Double,max:Double,color:UIColor,font:UIFont)->MaxMinAttrModel
    //回调坐标轴刻度值，同时传入对应方向标签配置的颜色和字体
    @objc optional func lineChartViewAxisGraduationFormatStr(chartView:LineChartView,direction:AxisDirection,value:Double,color:UIColor,font:UIFont)->NSAttributedString?
    //回调底部首尾时间标签 X 值，同时传入当前标签配置的颜色和字体
    @objc optional func lineChartViewBottomAxisMaxMinFormatStr(chartView:LineChartView,x:Double,color:UIColor,font:UIFont)->NSAttributedString

    /// 当前点击的点的格式化字符串
    /// - Parameters:
    ///   - x: 当前点击的数据的x
    ///   - y: 当前点击的数据的x
    ///   - color: 当前点详情配置的文字颜色
    ///   - font: 当前点详情配置的字体
    /// - Returns: 格式化后的 X、Y 富文本
    @objc optional func lineChartViewTapedItemFormatStrs(chartView:LineChartView,x:Double,y:Double,color:UIColor,font:UIFont)->XYAttrModel

}


@objcMembers class LineChartView: UIView,UIGestureRecognizerDelegate {
    weak var delegate:LineChartViewDelegate?
    private lazy var drawer = LineChartDrawer(chartView: self)
    var chartModel = ChartModel(){
        didSet{
            dealData()
        }
    }
    //用于保存手势的临时位置
    private var tempMinX:CGFloat = 0
    //用于保存手势的临时位置
    private var tempMaxX:CGFloat = 0
    //用于保存手势的临时位置
    private var pinchLocation:CGPoint = .zero
    //标记是否正在拖动tapedItem
    private var isLabelPaning = false
    // 模拟 UIScrollView 横向减速效果
    private var decelerationDisplayLink: CADisplayLink?
    private var decelerationVelocityX: CGFloat = 0
    private var lastDecelerationTimestamp: CFTimeInterval = 0
    private let decelerationStartVelocityThreshold: CGFloat = 120
    private let decelerationStopVelocityThreshold: CGFloat = 5
    //重绘视图
    override func draw(_ layer: CALayer, in ctx: CGContext) {
        super.draw(layer, in: ctx)
        dealModels()
        drawer.draw(layer: layer,ctx: ctx, chartModel: chartModel)
    }
    override func draw(_ rect: CGRect) {
        super.draw(rect)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        stopDeceleration()
        super.touchesBegan(touches, with: event)
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        addTapGesture()
        setupPanGesture()
        setupPinchGesture()
    }
    
    func reloadData() {
        dealData()
        setNeedsDisplay()
    }

    func dealData(){
        let xs = chartModel.lineModel.points.map { $0.x }
        let now = Date().timeIntervalSince1970
        //xRangeType = .distaceByNow的时候，数据超出当前时间，初始拖动会闪动，考虑到数据一般不会超出当前时间，暂不修改
        chartModel.minX = xs.min() ?? now
        chartModel.maxX = xs.max() ?? now
        chartModel.lineModel.points.sort(by: {$0.x<$1.x})
        dealModels()
        changeDateMode(mode: chartModel.dateMode)
        delegate?.lineChartViewDateModeChanged?(chartView: self, mode: chartModel.dateMode)
        delegate?.lineChartViewXRangeChanged?(chartView: self, min: chartModel.minX, max: chartModel.maxX)
    }

    func dealModels(){
        let visibleData = visibleDataForCurrentRange()
        updateYRange(using: visibleData)
        updateGapAreas(using: visibleData)
        delegate?.lineChartViewYRangeChanged?(chartView: self, min: chartModel.minY, max: chartModel.maxY)
        chartModel.lineModel.pointsShouldDraw = resampleLTTB(data: visibleData, threshold: 200)
        guard case .distance = chartModel.gapStyle else { return }
        addGapModel()
    }

    /// 获取当前 X 轴窗口内的数据，并为平滑曲线保留额外参考点。
    private func visibleDataForCurrentRange() -> [ChartPointModel] {
        let points = chartModel.lineModel.points
        guard !points.isEmpty else { return [] }

        let extraReferenceCount = curveReferencePointCount() - 1
        let leftIndex = points.lastIndex(where: { $0.x <= chartModel.minX }) ?? 0
        let rightIndex = points.firstIndex(where: { $0.x >= chartModel.maxX }) ?? (points.count - 1)
        let startIndex = max(0, leftIndex - extraReferenceCount)
        let endIndex = min(points.count - 1, rightIndex + extraReferenceCount)
        return Array(points[startIndex...endIndex])
    }

    private func curveReferencePointCount() -> Int {
        switch chartModel.lineModel.datalineStyle {
        case .monotoneCubic, .catmullRom:
            return 2
        case .straight, .bezier:
            return 1
        }
    }

    private func updateYRange(using visibleData: [ChartPointModel]) {
        let range = yRange(using: visibleData)
        chartModel.minY = range.min
        chartModel.maxY = range.max
    }

    private func yRange(using visibleData: [ChartPointModel]) -> (min: CGFloat, max: CGFloat) {
        switch chartModel.yRangeType {
        case .selfAdaptAll:
            let ys = chartModel.lineModel.points.map { $0.y }
            return (CGFloat(ys.min() ?? 0), CGFloat(ys.max() ?? 0))
        case .selfAdaptVisible:
            let ys = visibleData.map { $0.y }
            return (CGFloat(ys.min() ?? 0), CGFloat(ys.max() ?? 0))
        case .selfAdaptVisibleWithType(let type):
            let ys = visibleData.map { $0.y }
            let minY = ys.min() ?? 0
            let maxY = ys.max() ?? 0
            let padding = min(max((maxY - minY) * 0.3, 0.2), 2)
            let range = (min: CGFloat(minY - padding), max: CGFloat(maxY + padding))
            guard type == .humidity else { return range }
            return (max(0, range.min), min(100, range.max))
        case .fixed(let min, let max):
            return (CGFloat(min), CGFloat(max))
        case .selfAdaptVisibleWithMinMax(let min,let max):
            let ys = visibleData.map { $0.y }
            let dataMin = ys.min() ?? 0
            let dataMax = ys.max() ?? 0
            return (CGFloat(Swift.min(min, dataMin)), CGFloat(Swift.max(max, dataMax)))
        }
    }

    private func updateGapAreas(using visibleData: [ChartPointModel]) {
        switch chartModel.gapStyle {
        case .none:
            clearGapData()
        case .distance(let distance):
            chartModel.lineModel.emptyAreas = filterPointsByXDistance(visibleData, threshold: distance)
        }
    }

    private func clearGapData() {
        chartModel.lineModel.emptyAreas.removeAll()
        guard chartModel.tapedItem?.dataType == .gap else { return }
        chartModel.tapedItem = nil
    }

    //通过两点的距离获取空数据区域
    func filterPointsByXDistance(_ points: [ChartPointModel], threshold: CGFloat) -> [horizontalEmptyAreaModel] {
        
        guard threshold > 0, points.count > 1 else { return [] }
        
        var result: [horizontalEmptyAreaModel] = []
        
        for i in 0..<(points.count - 1) {
            let currentPoint = points[i]
            let nextPoint = points[i + 1]
            guard nextPoint.dataType == .data else { continue }
            // 检查后一个点比前一个点的x值是否大于threshold
            guard nextPoint.x - currentPoint.x > threshold else { continue }
            result.append(horizontalEmptyAreaModel(left: currentPoint.x, right: nextPoint.x))
        }
        return result
    }

    
    /// 添加gap模型，便于使用chartpointmodel一样的交互逻辑
    func addGapModel(){
        for arer in chartModel.lineModel.emptyAreas{
            let model = ChartPointModel()
            model.dataType = .gap
            model.x = (arer.left+arer.right)*0.5
            model.y = chartModel.maxY
            model.gapLeft = arer.left
            model.gapRight = arer.right
            if chartModel.tapedItem?.dataType == .gap&&model.x == chartModel.tapedItem?.x{
                model.style = chartModel.tapedItem?.style ?? .normal
            }
            chartModel.lineModel.pointsShouldDraw.append(model)
        }
        chartModel.lineModel.pointsShouldDraw.sort(by: {$0.x<$1.x})
    }

    

    /// 数据量多的时候重载样
    /// - Parameters:
    ///   - data: 总数据
    ///   - threshold: 最后剩余数据个数
    /// - Returns: 最后剩余数据数组
    func resampleLTTB(
        data: [ChartPointModel],
        threshold: Int
    ) -> [ChartPointModel] {
        guard threshold < data.count else { return data }
        guard threshold > 2, let firstPoint = data.first, let lastPoint = data.last else { return data }
        
        let bucketSize = Double(data.count - 2) / Double(threshold - 2)
        var result = [firstPoint]
        var previousSelectedIndex = 0
        
        for i in 0..<(threshold - 2) {
            let rangeStart = Int(Double(i + 1) * bucketSize) + 1
            let rangeEnd = Int(Double(i + 2) * bucketSize) + 1
            let nextEnd = Int(Double(i + 3) * bucketSize) + 1
            let candidateRange = rangeStart..<min(rangeEnd, data.count)
            let averagePoint = averagePoint(
                in: data,
                range: rangeStart..<min(nextEnd, data.count),
                divisor: nextEnd - rangeStart
            )
            let selectedIndex = largestTrianglePointIndex(
                in: data,
                candidateRange: candidateRange,
                previousIndex: previousSelectedIndex,
                averagePoint: averagePoint
            )

            result.append(contentsOf: preservedPoints(in: data, range: candidateRange))
            result.append(data[selectedIndex])
            let selectedPoint = data[selectedIndex]
            previousSelectedIndex = data.firstIndex {
                $0.x == selectedPoint.x && $0.y == selectedPoint.y
            } ?? selectedIndex
        }
        
        result.append(lastPoint)
        appendIfMissing(data.min(by: { $0.y < $1.y }), to: &result)
        appendIfMissing(data.max(by: { $0.y < $1.y }), to: &result)
        result.sort { $0.x < $1.x }
        return result
    }

    private func averagePoint(
        in data: [ChartPointModel],
        range: Range<Int>,
        divisor: Int
    ) -> CGPoint {
        let divisor = CGFloat(divisor)
        let averageX = data[range].map(\.x).reduce(0, +) / divisor
        let averageY = data[range].map(\.y).reduce(0, +) / divisor
        return CGPoint(x: averageX, y: averageY)
    }

    private func largestTrianglePointIndex(
        in data: [ChartPointModel],
        candidateRange: Range<Int>,
        previousIndex: Int,
        averagePoint: CGPoint
    ) -> Int {
        var largestArea: CGFloat = -1
        var selectedIndex = candidateRange.lowerBound
        let previousPoint = data[previousIndex]

        for index in candidateRange {
            let point = data[index]
            let area = abs(
                (previousPoint.x - averagePoint.x) * (point.y - previousPoint.y) -
                (previousPoint.x - point.x) * (averagePoint.y - previousPoint.y)
            )
            guard area > largestArea else { continue }
            largestArea = area
            selectedIndex = index
        }
        return selectedIndex
    }

    private func preservedPoints(
        in data: [ChartPointModel],
        range: Range<Int>
    ) -> [ChartPointModel] {
        data[range].filter { point in
            let isSelectedPoint = point.x == chartModel.tapedItem?.x && chartModel.tapedItem?.style != .normal
            return isSelectedPoint || point.dataType == .gap
        }
    }

    private func appendIfMissing(
        _ point: ChartPointModel?,
        to result: inout [ChartPointModel]
    ) {
        guard let point, !result.contains(where: { $0 === point }) else { return }
        result.append(point)
    }

    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        stopDeceleration()
    }

    
    /// 设置窗口最大最小X
    /// - Parameters:
    ///   - min: 最小X
    ///   - max: 最大X
    func changeXRange(min:Double,max:Double){
        updateXRange(min: min, max: max, isUserInteraction: false)
    }

    private func changeXRangeByUserInteraction(min: Double, max: Double) {
        updateXRange(min: min, max: max, isUserInteraction: true)
    }

    private func updateXRange(min: Double, max: Double, isUserInteraction: Bool) {
        let range = constrainedXRange(min: min, max: max)
        chartModel.minX = range.min
        chartModel.maxX = range.max
        setNeedsDisplay()
        notifyXRangeChanged(isUserInteraction: isUserInteraction)
        autoChangeDateMode()
    }

    /// 根据配置集中约束 X 轴范围，外部设置、拖动和缩放共用同一套边界。
    private func constrainedXRange(min: Double, max: Double) -> (min: CGFloat, max: CGFloat) {
        switch chartModel.XRangeType {
        case .unlimited:
            return (CGFloat(min), CGFloat(max))
        case .limitedByData:
            let dataMin = chartModel.lineModel.points.first?.x ?? min
            let dataMax = chartModel.lineModel.points.last?.x ?? max
            return (CGFloat(Swift.max(min, dataMin)), CGFloat(Swift.min(max, dataMax)))
        case .distaceByNow(let distance):
            let now = Date().timeIntervalSince1970
            return (CGFloat(Swift.max(min, now - distance)), CGFloat(Swift.min(max, now)))
        }
    }

    private func notifyXRangeChanged(isUserInteraction: Bool) {
        delegate?.lineChartViewXRangeChanged?(chartView: self, min: chartModel.minX, max: chartModel.maxX)
        guard isUserInteraction else { return }
        delegate?.lineChartViewXRangeChangedByUserInteraction?(
            chartView: self,
            min: chartModel.minX,
            max: chartModel.maxX
        )
    }
    //外部设置模式的时候自动展示当前位置合适的范围
    func changeDateMode(mode:DateMode){
        chartModel.dateMode = mode
        switch chartModel.dateMode {
        case .hour:
            chartModel.minX = chartModel.maxX-3600
        case .day:
            chartModel.minX = chartModel.maxX-3600*24
        case .week:
            chartModel.minX = chartModel.maxX-3600*24*7
        case .month:
            chartModel.minX = chartModel.maxX-3600*24*30
        case .year:
            chartModel.minX = chartModel.maxX-3600*24*30*12
        case .none:
            break
        }
        self.setNeedsDisplay()
        delegate?.lineChartViewXRangeChanged?(chartView: self, min: chartModel.minX, max: chartModel.maxX)
    }

    
    //根据显示范围自定确定日期显示模式
    private func autoChangeDateMode(){
        let range = chartModel.maxX - chartModel.minX
        if range <= 3600{
            chartModel.dateMode = .day
        }else if range <= 3600*24{
            chartModel.dateMode = .day
        }else if range <= 3600*24*7{
            chartModel.dateMode = .week
        }else if range <= 3600*24*30{
            chartModel.dateMode = .month
        }else if range <= 3600*24*30*12{
            chartModel.dateMode = .year
        }
        self.delegate?.lineChartViewDateModeChanged?(chartView: self, mode: chartModel.dateMode)
    }
    private func addTapGesture(){
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        addGestureRecognizer(tap)
    }
    ///处理点击事件
    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        stopDeceleration()
        let location = gesture.location(in: self)
        guard !dismissTapedItemIfNeeded(at: location) else { return }
        selectNearestItem(at: location)
    }

    private func dismissTapedItemIfNeeded(at location: CGPoint) -> Bool {
        guard let item = chartModel.tapedItem, item.style != .normal else { return false }
        guard tapedItemDetailFrame(item).contains(location) else { return false }
        item.style = .normal
        chartModel.tapedItem = nil
        setNeedsDisplay()
        return true
    }

    private func selectNearestItem(at location: CGPoint) {
        let dataPoint = dataPointFromPointInView(point: location)
        let item = nearestItem(in: chartModel.lineModel.pointsShouldDraw, to: dataPoint.x)
        chartModel.tapedItem?.style = .normal
        chartModel.tapedItem = item
        chartModel.tapedItem?.style = .circle(radius: 8, width: 2, color: .gray)
        setNeedsDisplay()
    }

    private func tapedItemDetailFrame(_ item: ChartPointModel) -> CGRect {
        let center = drawer.deteminItemDetailCenter(item: item)
        return CGRect(
            x: center.x - item.detailSize.width * 0.5,
            y: center.y - item.detailSize.height * 0.5,
            width: item.detailSize.width,
            height: item.detailSize.height
        )
    }

    //数据点和view的pt之间的转换
    private func dataPointFromPointInView(point:CGPoint)->CGPoint{
        let x = chartModel.minX + (point.x-chartModel.chartContentInsert.left)/(self.bounds.width-chartModel.chartContentInsert.left-chartModel.chartContentInsert.right)*(chartModel.maxX-chartModel.minX)
        let y = chartModel.minY + (self.bounds.height-point.y-chartModel.chartContentInsert.bottom)/(self.bounds.height-chartModel.chartContentInsert.top-chartModel.chartContentInsert.bottom)*(chartModel.maxY-chartModel.minY)
        return CGPoint.init(x: x, y: y)
    }
    //获取最近点击事件的位置最近的一个数据
    private func nearestItem(
        in items: [ChartPointModel],
        to x: Double
    ) -> ChartPointModel? {
        guard !items.isEmpty else { return nil }
        return items.filter({$0.dataType == .data}).min {
            abs($0.x - x) < abs($1.x - x)
        }
    }

    
    private func setupPanGesture() {
        let panGesture = UIPanGestureRecognizer(
            target: self,
            action: #selector(handlePan(_:))
        )
        self.addGestureRecognizer(panGesture)
        panGesture.delegate = self
        self.isUserInteractionEnabled = true
    }
    //滑动手势只有左右滑动的时候生效
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer,pan.view == self else {
            return true
        }
        let velocity = pan.velocity(in: self)
        // 横向滑动才触发
        return abs(velocity.x) > abs(velocity.y)
    }
    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        switch gesture.state {
        case .began:
            beginPan(gesture)
        case .changed:
            changePan(gesture)
        case .ended:
            endPan(gesture)
        case .cancelled, .failed:
            cancelPan()
        default:
            break
        }
    }

    private func beginPan(_ gesture: UIPanGestureRecognizer) {
        stopDeceleration()
        guard let item = chartModel.tapedItem, item.style != .normal else {
            isLabelPaning = false
            return
        }
        isLabelPaning = tapedItemDetailFrame(item).contains(gesture.location(in: self))
    }

    private func changePan(_ gesture: UIPanGestureRecognizer) {
        guard !isLabelPaning else {
            selectNearestItem(at: gesture.location(in: self))
            return
        }
        let translation = gesture.translation(in: self)
        gesture.setTranslation(.zero, in: self)
        _ = shiftVisibleRange(by: dataOffsetFromViewTranslation(translation.x))
    }

    private func endPan(_ gesture: UIPanGestureRecognizer) {
        let wasPanningLabel = isLabelPaning
        isLabelPaning = false
        guard !wasPanningLabel else { return }
        startDeceleration(with: gesture.velocity(in: self).x)
    }

    private func cancelPan() {
        isLabelPaning = false
        stopDeceleration()
    }

    private func setupPinchGesture() {
        // 创建 Pinch 手势识别器
        let pinchGesture = UIPinchGestureRecognizer(
            target: self,
            action: #selector(handlePinch(_:))
        )
        // 将手势添加到视图
        self.addGestureRecognizer(pinchGesture)
    }

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        switch gesture.state {
        case .began:
            beginPinch(gesture)
        case .changed:
            changePinch(gesture)
        default:
            break
        }
    }

    private func beginPinch(_ gesture: UIPinchGestureRecognizer) {
        stopDeceleration()
        pinchLocation = gesture.location(in: self)
        tempMaxX = chartModel.maxX
        tempMinX = chartModel.minX
    }

    private func changePinch(_ gesture: UIPinchGestureRecognizer) {
        let locationX = dataX(at: pinchLocation, minX: tempMinX, maxX: tempMaxX)
        let scale = 1 / gesture.scale
        let proposedRange = (
            min: locationX - (locationX - tempMinX) * scale,
            max: locationX + (tempMaxX - locationX) * scale
        )
        let range = rangeRespectingMinimumWidth(proposedRange, anchorX: locationX)
        changeXRangeByUserInteraction(min: range.min, max: range.max)
    }

    private func dataX(at location: CGPoint, minX: CGFloat, maxX: CGFloat) -> CGFloat {
        let contentWidth = bounds.width - chartModel.chartContentInsert.left - chartModel.chartContentInsert.right
        guard contentWidth > 0 else { return minX }
        let ratio = (location.x - chartModel.chartContentInsert.left) / contentWidth
        return ratio * (maxX - minX) + minX
    }

    private func rangeRespectingMinimumWidth(
        _ range: (min: CGFloat, max: CGFloat),
        anchorX: CGFloat
    ) -> (min: CGFloat, max: CGFloat) {
        let minimumWidth = max(chartModel.minimumXRange, 0)
        guard minimumWidth > 0, range.max - range.min < minimumWidth else { return range }

        let originalWidth = tempMaxX - tempMinX
        let anchorRatio = originalWidth > 0
            ? min(max((anchorX - tempMinX) / originalWidth, 0), 1)
            : 0.5
        let minX = anchorX - minimumWidth * anchorRatio
        return (minX, minX + minimumWidth)
    }

    private func dataOffsetFromViewTranslation(_ translationX: CGFloat) -> Double {
        guard self.layer.bounds.width > 0 else { return 0 }
        return Double((translationX / self.layer.bounds.width) * CGFloat(chartModel.maxX - chartModel.minX))
    }

    @discardableResult
    private func shiftVisibleRange(by dataOffset: Double) -> Bool {
        let newMinX = chartModel.minX - dataOffset
        let newMaxX = chartModel.maxX - dataOffset
        
        switch chartModel.XRangeType {
        case .unlimited:
            changeXRangeByUserInteraction(min: newMinX, max: newMaxX)
            return true
        case .limitedByData:
            return shiftRangeWithinDataBounds(newMinX: newMinX, newMaxX: newMaxX)
        case .distaceByNow(let distance):
            let now = Date().timeIntervalSince1970
            return shiftRange(
                newMinX: newMinX,
                newMaxX: newMaxX,
                lowerBound: now - distance,
                upperBound: now
            )
        }
    }

    private func shiftRangeWithinDataBounds(newMinX: CGFloat, newMaxX: CGFloat) -> Bool {
        let lowerBound = chartModel.lineModel.points.first?.x ?? newMinX
        let upperBound = chartModel.lineModel.points.last?.x ?? newMaxX
        return shiftRange(
            newMinX: newMinX,
            newMaxX: newMaxX,
            lowerBound: lowerBound,
            upperBound: upperBound
        )
    }

    private func shiftRange(
        newMinX: CGFloat,
        newMaxX: CGFloat,
        lowerBound: CGFloat,
        upperBound: CGFloat
    ) -> Bool {
        if newMinX < lowerBound {
            applyBoundaryShift(lowerBound - chartModel.minX)
            return false
        }
        if newMaxX > upperBound {
            applyBoundaryShift(upperBound - chartModel.maxX)
            return false
        }
        changeXRangeByUserInteraction(min: newMinX, max: newMaxX)
        return true
    }

    private func applyBoundaryShift(_ distance: CGFloat) {
        guard distance != 0 else { return }
        changeXRangeByUserInteraction(
            min: chartModel.minX + distance,
            max: chartModel.maxX + distance
        )
    }

    private func startDeceleration(with velocityX: CGFloat) {
        stopDeceleration()
        guard chartModel.enableDeceleration else { return }
        // 过滤手指离开瞬间的轻微抖动，避免出现非预期的小惯性位移
        guard abs(velocityX) > decelerationStartVelocityThreshold else { return }
        decelerationVelocityX = velocityX
        lastDecelerationTimestamp = 0
        let displayLink = CADisplayLink(target: self, selector: #selector(handleDecelerationTick(_:)))
        displayLink.add(to: .main, forMode: .common)
        decelerationDisplayLink = displayLink
    }

    private func stopDeceleration() {
        decelerationDisplayLink?.invalidate()
        decelerationDisplayLink = nil
        decelerationVelocityX = 0
        lastDecelerationTimestamp = 0
    }

    @objc private func handleDecelerationTick(_ displayLink: CADisplayLink) {
        if lastDecelerationTimestamp == 0 {
            lastDecelerationTimestamp = displayLink.timestamp
            return
        }
        
        let deltaTime = displayLink.timestamp - lastDecelerationTimestamp
        lastDecelerationTimestamp = displayLink.timestamp
        
        let didMove = shiftVisibleRange(by: dataOffsetFromViewTranslation(decelerationVelocityX * CGFloat(deltaTime)))
        let rate = CGFloat(pow(Double(UIScrollView.DecelerationRate.normal.rawValue), deltaTime * 1000))
        decelerationVelocityX *= rate
        
        if !didMove || abs(decelerationVelocityX) < decelerationStopVelocityThreshold {
            stopDeceleration()
        }
    }

    
}
