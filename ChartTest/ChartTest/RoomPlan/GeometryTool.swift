//
//  GeometryTool.swift
//  ChartTest
//
//  Geometry helpers shared by the RoomPlan editing and signal views.
//

import UIKit

/// Stateless geometry helpers used by the RoomPlan canvas.
final class GeometryTool {
    private init() {}

    /// Returns the square of a scalar value.
    static func square(_ value: CGFloat) -> CGFloat {
        value * value
    }

    /// Returns the Euclidean distance between two points.
    static func getDistance(pointStart: CGPoint, pointEnd: CGPoint) -> CGFloat {
        hypot(pointEnd.x - pointStart.x, pointEnd.y - pointStart.y)
    }

    /// Tests whether a point is inside a polygon.
    ///
    /// Points on an edge are treated as inside. This is important for the
    /// RoomPlan editor because a touch exactly on a wall must still select it.
    static func pointInRegion(point: CGPoint, region: [CGPoint]) -> Bool {
        guard region.count >= 3 else {
            return false
        }

        var inside = false
        let epsilon = CGFloat.ulpOfOne.squareRoot() * 10

        for index in region.indices {
            let nextIndex = region.index(after: index) == region.endIndex
                ? region.startIndex
                : region.index(after: index)
            let start = region[index]
            let end = region[nextIndex]

            if pointOnSegment(point, start: start, end: end, epsilon: epsilon) {
                return true
            }

            let crossesY = (start.y > point.y) != (end.y > point.y)
            guard crossesY else {
                continue
            }

            let intersectionX =
                (end.x - start.x) * (point.y - start.y) /
                (end.y - start.y) + start.x
            if point.x < intersectionX {
                inside.toggle()
            }
        }

        return inside
    }

    /// Tests whether two closed line segments intersect.
    static func judgeLineCross(
        A1: CGPoint,
        A2: CGPoint,
        B1: CGPoint,
        B2: CGPoint
    ) -> Bool {
        let epsilon = CGFloat.ulpOfOne.squareRoot() * 10
        let orientation1 = orientation(A1, A2, B1)
        let orientation2 = orientation(A1, A2, B2)
        let orientation3 = orientation(B1, B2, A1)
        let orientation4 = orientation(B1, B2, A2)

        if oppositeSigns(orientation1, orientation2, epsilon: epsilon) &&
            oppositeSigns(orientation3, orientation4, epsilon: epsilon) {
            return true
        }

        return (abs(orientation1) <= epsilon &&
                pointOnSegment(B1, start: A1, end: A2, epsilon: epsilon)) ||
            (abs(orientation2) <= epsilon &&
             pointOnSegment(B2, start: A1, end: A2, epsilon: epsilon)) ||
            (abs(orientation3) <= epsilon &&
             pointOnSegment(A1, start: B1, end: B2, epsilon: epsilon)) ||
            (abs(orientation4) <= epsilon &&
             pointOnSegment(A2, start: B1, end: B2, epsilon: epsilon))
    }

    private static func orientation(
        _ first: CGPoint,
        _ second: CGPoint,
        _ third: CGPoint
    ) -> CGFloat {
        (second.x - first.x) * (third.y - first.y) -
            (second.y - first.y) * (third.x - first.x)
    }

    private static func oppositeSigns(
        _ first: CGFloat,
        _ second: CGFloat,
        epsilon: CGFloat
    ) -> Bool {
        (first > epsilon && second < -epsilon) ||
            (first < -epsilon && second > epsilon)
    }

    private static func pointOnSegment(
        _ point: CGPoint,
        start: CGPoint,
        end: CGPoint,
        epsilon: CGFloat
    ) -> Bool {
        abs(orientation(start, end, point)) <= epsilon &&
            point.x >= min(start.x, end.x) - epsilon &&
            point.x <= max(start.x, end.x) + epsilon &&
            point.y >= min(start.y, end.y) - epsilon &&
            point.y <= max(start.y, end.y) + epsilon
    }
}
