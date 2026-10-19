//
//  RoomPlan3DView.swift
//  ChartTest
//

import SceneKit
import UIKit

/// SceneKit 版本的户型预览视图。
final class RoomPlan3DView: UIView {
    /// 当前用于生成 3D 场景的楼层模型。
    var floorModel: FloorModel? {
        didSet {
            guard oldValue !== floorModel else { return }
            reloadScene()
        }
    }

    private let sceneView = SCNView(frame: .zero)
    private let scene = SCNScene()
    private let contentNode = SCNNode()
    private let targetNode = SCNNode()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureSceneView()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configureSceneView() {
        backgroundColor = UIColor(red: 0.025, green: 0.035, blue: 0.08, alpha: 1)
        sceneView.translatesAutoresizingMaskIntoConstraints = false
        sceneView.scene = scene
        sceneView.allowsCameraControl = true
        sceneView.autoenablesDefaultLighting = false
        sceneView.antialiasingMode = .multisampling4X
        sceneView.backgroundColor = backgroundColor
        addSubview(sceneView)
        NSLayoutConstraint.activate([
            sceneView.leadingAnchor.constraint(equalTo: leadingAnchor),
            sceneView.trailingAnchor.constraint(equalTo: trailingAnchor),
            sceneView.topAnchor.constraint(equalTo: topAnchor),
            sceneView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        scene.rootNode.addChildNode(contentNode)
        scene.rootNode.addChildNode(targetNode)
        addLighting()
    }

    private func addLighting() {
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = UIColor(white: 0.6, alpha: 1)
        ambient.intensity = 850
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        let key = SCNLight()
        key.type = .omni
        key.color = UIColor.white
        key.intensity = 1200
        let keyNode = SCNNode()
        keyNode.light = key
        keyNode.position = SCNVector3(0, 500, 300)
        scene.rootNode.addChildNode(keyNode)
    }

    private func reloadScene() {
        contentNode.childNodes.forEach { $0.removeFromParentNode() }
        guard let floorModel else {
            return
        }

        let points = floorModel.rooms.flatMap { $0.getPointsFromElement() }
        guard !points.isEmpty else {
            configureCamera(center: SCNVector3Zero, size: 300)
            return
        }

        var minX = CGFloat.greatestFiniteMagnitude
        var maxX = -CGFloat.greatestFiniteMagnitude
        var minY = CGFloat.greatestFiniteMagnitude
        var maxY = -CGFloat.greatestFiniteMagnitude
        for point in points {
            minX = min(minX, point.x)
            maxX = max(maxX, point.x)
            minY = min(minY, point.y)
            maxY = max(maxY, point.y)
        }

        let centerX = (minX + maxX) * 0.5
        let centerY = (minY + maxY) * 0.5
        let size = max(maxX - minX, maxY - minY)
        let scale = min(bounds.width, bounds.height) > 0
            ? min(bounds.width, bounds.height) / max(size, 1) * 0.7
            : 1

        for room in floorModel.rooms {
            let node = makeRoomNode(room: room, centerX: centerX, centerY: centerY, scale: scale)
            contentNode.addChildNode(node)
        }

        let floorNode = makeFloorNode(
            minX: minX,
            maxX: maxX,
            minY: minY,
            maxY: maxY,
            centerX: centerX,
            centerY: centerY,
            scale: scale
        )
        contentNode.insertChildNode(floorNode, at: 0)
        configureCamera(
            center: SCNVector3(0, 20, 0),
            size: max(size * scale, 180)
        )
    }

    private func makeRoomNode(
        room: RoomModel,
        centerX: CGFloat,
        centerY: CGFloat,
        scale: CGFloat
    ) -> SCNNode {
        let points = room.getPointsFromElement()
        let path = UIBezierPath()
        for (index, point) in points.enumerated() {
            let x = (point.x - centerX) * scale
            // SCNShape 绕 X 轴旋转后会再次反转路径 Y，因此这里使用负值，
            // 让地板最终的世界 Z 与墙体端点保持同一方向。
            let z = -(point.y - centerY) * scale
            if index == 0 {
                path.move(to: CGPoint(x: x, y: z))
            } else {
                path.addLine(to: CGPoint(x: x, y: z))
            }
        }
        path.close()

        let node = SCNNode()

        // 只生成很薄的地板，不使用整体挤出，避免出现天花板。
        let floorShape = SCNShape(path: path, extrusionDepth: 1)
        floorShape.chamferRadius = 0
        floorShape.materials = [floorMaterial()]
        let floorNode = SCNNode(geometry: floorShape)
        floorNode.eulerAngles.x = -.pi / 2
        floorNode.position.y = 0
        node.addChildNode(floorNode)

        // 墙体和门独立绘制，门的位置不再被实体墙封住。
        for element in room.roomElements {
            let start = SCNVector3(
                (element.startPoint.x - centerX) * scale,
                0,
                (element.startPoint.y - centerY) * scale
            )
            let end = SCNVector3(
                (element.endPoint.x - centerX) * scale,
                0,
                (element.endPoint.y - centerY) * scale
            )
            switch element.type {
            case .wall:
                node.addChildNode(makeWallNode(start: start, end: end))
            case .door:
                // 门标记只绘制门框和门扇，不生成实体墙。
                node.addChildNode(makeDoorNode(start: start, end: end))
            case .window:
                // 窗户使用半透明玻璃，不生成实体墙。
                node.addChildNode(makeWindowNode(start: start, end: end))
            case .empty:
                // 空元素不绘制任何 3D 几何体。
                break
            }
        }
        return node
    }

    private func makeWallNode(start: SCNVector3, end: SCNVector3) -> SCNNode {
        makeSegmentNode(
            start: start,
            end: end,
            height: 64,
            thickness: 4,
            material: wallMaterial()
        )
    }

    private func makeDoorNode(start: SCNVector3, end: SCNVector3) -> SCNNode {
        let container = SCNNode()
        let dx = end.x - start.x
        let dz = end.z - start.z
        let length = sqrt(dx * dx + dz * dz)
        guard length > 0.1 else { return container }

        // 门不生成实体墙，只绘制白色半透明填充区域。
        let directionX = dx / length
        let directionZ = dz / length
        // 绘制薄的独立门扇，呈现门的方向，同时不补回完整墙体。
        let doorLength = max(length * 0.72, 12)
        let doorEnd = SCNVector3(
            start.x + directionX * doorLength,
            0,
            start.z + directionZ * doorLength
        )
        let doorMaterial = SCNMaterial()
        doorMaterial.diffuse.contents = UIColor.white
        doorMaterial.transparency = 0.52
        container.addChildNode(
            makeSegmentNode(
                start: start,
                end: doorEnd,
                height: 54,
                thickness: 1.5,
                material: doorMaterial
            )
        )
        return container
    }

    private func makeWindowNode(start: SCNVector3, end: SCNVector3) -> SCNNode {
        let dx = end.x - start.x
        let dz = end.z - start.z
        let length = sqrt(dx * dx + dz * dz)
        let box = SCNBox(width: CGFloat(length), height: 38, length: 2, chamferRadius: 0.5)
        let material = SCNMaterial()
        material.diffuse.contents = UIColor(red: 0.72, green: 0.9, blue: 1, alpha: 1)
        material.transparency = 0.48
        material.specular.contents = UIColor.white
        box.materials = [material]
        let node = SCNNode(geometry: box)
        node.position = SCNVector3(
            (start.x + end.x) * 0.5,
            19,
            (start.z + end.z) * 0.5
        )
        node.eulerAngles.y = -atan2(dz, dx)
        return node
    }

    private func makeSegmentNode(
        start: SCNVector3,
        end: SCNVector3,
        height: CGFloat,
        thickness: CGFloat,
        material: SCNMaterial
    ) -> SCNNode {
        let dx = end.x - start.x
        let dz = end.z - start.z
        let length = sqrt(dx * dx + dz * dz)
        let box = SCNBox(
            width: CGFloat(length),
            height: height,
            length: thickness,
            chamferRadius: 0.8
        )
        box.materials = [material]
        let node = SCNNode(geometry: box)
        node.position = SCNVector3(
            (start.x + end.x) * 0.5,
            Float(height) * 0.5,
            (start.z + end.z) * 0.5
        )
        node.eulerAngles.y = -atan2(dz, dx)
        return node
    }

    private func floorMaterial() -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = UIColor(red: 0.84, green: 0.86, blue: 0.89, alpha: 1)
        material.transparency = 0.9
        material.isDoubleSided = true
        material.specular.contents = UIColor.white.withAlphaComponent(0.25)
        return material
    }

    private func wallMaterial() -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = UIColor(red: 0.48, green: 0.68, blue: 0.92, alpha: 1)
        material.transparency = 0.72
        material.isDoubleSided = true
        material.specular.contents = UIColor.white.withAlphaComponent(0.45)
        return material
    }

    private func makeFloorNode(
        minX: CGFloat,
        maxX: CGFloat,
        minY: CGFloat,
        maxY: CGFloat,
        centerX: CGFloat,
        centerY: CGFloat,
        scale: CGFloat
    ) -> SCNNode {
        let width = max((maxX - minX) * scale + 80, 180)
        let depth = max((maxY - minY) * scale + 80, 180)
        let floor = SCNBox(width: width, height: 4, length: depth, chamferRadius: 2)
        let material = SCNMaterial()
        material.diffuse.contents = UIColor(red: 0.08, green: 0.12, blue: 0.24, alpha: 0.92)
        material.specular.contents = UIColor.clear
        floor.materials = [material]
        let node = SCNNode(geometry: floor)
        node.position = SCNVector3(0, -3, 0)
        return node
    }

    private func configureCamera(center: SCNVector3, size: CGFloat) {
        sceneView.pointOfView?.removeFromParentNode()
        let camera = SCNCamera()
        camera.fieldOfView = 42
        camera.zNear = 1
        camera.zFar = 10000
        let cameraNode = SCNNode()
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(size * 0.9, size * 0.75, size * 1.15)
        scene.rootNode.addChildNode(cameraNode)

        targetNode.position = center
        let lookAt = SCNLookAtConstraint(target: targetNode)
        lookAt.isGimbalLockEnabled = true
        cameraNode.constraints = [lookAt]
    }

}
