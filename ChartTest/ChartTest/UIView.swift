//
//  UIView.swift
//  XHFoundation
//
//  Created by Fylian on 2022/3/17.
//  Copyright © 2022 Fylian. All rights reserved.
//

import UIKit
@objc public extension UIView {
    /// 顶部安全区域偏移量 Iphone X = 44 其他 20
    @objc var kSafeAreaTopInset: CGFloat {
        return UIDevice.xh_isFullSrceen() ? 44 : 20
    }
    
    /// 底部安全区域偏移量
    @objc var kSafeAreaBottomInset: CGFloat {
        return UIDevice.xh_isFullSrceen() ? 34 : 0
    }
    
    var kTabBarHeight: CGFloat {
        return UIDevice.xh_isFullSrceen() ? 49+34 : 49
    }
    
    /// 导航栏高度
    @objc var kNavigationbarHeight: CGFloat {
//        return UIDevice.xh_isFullSrceen() ? 88 : 64
        if #available(iOS 13.0, *) {
            guard let window = UIApplication.shared.keyWindow  else { return 64}
            let topPadding = window.safeAreaInsets.top > 0 ? window.safeAreaInsets.top:20
            return topPadding+44
        } else {
            let statusBarHeight = UIApplication.shared.statusBarFrame.size.height
            return statusBarHeight + 44
        }
    }
    
    @objc var kScreenWidth: CGFloat {
        return UIScreen.main.bounds.size.width
    }
    
    @objc var kScreenHeight: CGFloat {
        return UIScreen.main.bounds.height
    }
    
    var parentViewController: UIViewController? {
        var parentResponder: UIResponder? = self
        while parentResponder != nil {
            parentResponder = parentResponder!.next
            if let viewController = parentResponder as? UIViewController {
                return viewController
            }
        }
        return nil
    }
}


 public extension UIView {
    func addGradient(from fromcolor: UIColor, to toColor: UIColor ) {
        let gradient = CAGradientLayer()
        gradient.frame = self.bounds
        gradient.colors = [fromcolor.cgColor, toColor.cgColor]
        self.layer.insertSublayer(gradient, at: 0)
    }
    
    func addGrandientColor(colors:[CGColor],startPoint:CGPoint,endPoint:CGPoint){
        let gradient = CAGradientLayer()
        gradient.frame = self.bounds
        gradient.startPoint = startPoint
        gradient.endPoint = endPoint
        gradient.colors = colors
        self.layer.insertSublayer(gradient, at: 0)
    }
    ///指定区域加入渐变色
    func addGrandientWithSpecificArea(bounds: CGRect, colors:[CGColor],startPoint:CGPoint,endPoint:CGPoint) {
        let gradient = CAGradientLayer()
        gradient.frame = bounds
        gradient.colors = colors
        self.layer.insertSublayer(gradient, at: 0)
    }
    
    func roundCorners(corners: UIRectCorner, radius: CGFloat) {
        let path = UIBezierPath(roundedRect: bounds, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        let mask = CAShapeLayer()
        mask.path = path.cgPath
        layer.mask = mask
    }
    

    func getImage(size: CGSize) -> UIImage{
//        UIGraphicsBeginImageContextWithOptions(size, self.isOpaque, 0.0)
//        //之前调用此方法截图出现白屏image
////        self.layer.render(in: UIGraphicsGetCurrentContext()!)
//        self.drawHierarchy(in: self.bounds, afterScreenUpdates: true)
//        let image:UIImage = UIGraphicsGetImageFromCurrentImageContext()!;
//        UIGraphicsEndImageContext();
//        return image;
        UIGraphicsBeginImageContextWithOptions(size, true, UIScreen.main.scale)
        self.drawHierarchy(in: self.bounds, afterScreenUpdates: true)
        if let image: UIImage = UIGraphicsGetImageFromCurrentImageContext() {
            UIGraphicsEndImageContext();
            return image;
        }else{
            return UIImage()
        }
    }
    
    //创建二维码图片
     func createQRForString(qrString: String?, qrImageName: String?) -> UIImage?{
        if let sureQRString = qrString {
            let stringData = sureQRString.data(using: .utf8,
                                               allowLossyConversion: false)
            // 创建一个二维码的滤镜
            let qrFilter = CIFilter(name: "CIQRCodeGenerator")!
            qrFilter.setValue(stringData, forKey: "inputMessage")
            qrFilter.setValue("H", forKey: "inputCorrectionLevel")
            let qrCIImage = qrFilter.outputImage
             
            // 创建一个颜色滤镜,黑白色
            let colorFilter = CIFilter(name: "CIFalseColor")!
            colorFilter.setDefaults()
            colorFilter.setValue(qrCIImage, forKey: "inputImage")
            colorFilter.setValue(CIColor(red: 0, green: 0, blue: 0), forKey: "inputColor0")
            colorFilter.setValue(CIColor(red: 1, green: 1, blue: 1), forKey: "inputColor1")
             
            // 返回二维码image
            let codeImage = UIImage(ciImage: colorFilter.outputImage!
                .transformed(by: CGAffineTransform(scaleX: 5, y: 5)))
             
            // logo
//            if let iconImage = R.image.appLogo() {
//                let rect = CGRect(x:0, y:0, width:codeImage.size.width,
//                                  height:codeImage.size.height)
//                UIGraphicsBeginImageContext(rect.size)
//
//                codeImage.draw(in: rect)
//                let avatarSize = CGSize(width:rect.size.width * 0.32,
//                                        height:rect.size.height * 0.32)
//                let x = (rect.width - avatarSize.width) * 0.5
//                let y = (rect.height - avatarSize.height) * 0.5
//                iconImage.draw(in: CGRect(x:x, y:y, width:avatarSize.width,
//                                          height:avatarSize.height))
//                let resultImage = UIGraphicsGetImageFromCurrentImageContext()
//
//                UIGraphicsEndImageContext()
//                return resultImage
//            }
            return codeImage
        }
        return nil
    }
    
    /// 设置阴影
    func setShadow(color: UIColor, offset: CGSize, opacity: Float, radius: CGFloat) {
        self.layer.shadowColor = color.cgColor
        self.layer.shadowOpacity = opacity
        self.layer.shadowRadius = radius
        self.layer.shadowOffset = offset
        self.layer.cornerRadius = radius
    }
}

 @objc public extension UIView {

    func removeAllSubviews() {
        for subView in self.subviews {
            subView.removeFromSuperview()
        }
    }

    @objc func currentNavController() -> UINavigationController? {
        var n = next
        while n != nil {
            if n is UINavigationController {
                return n as? UINavigationController
            }
            n = n?.next
        }
        return nil
    }

    @objc func currentViewController() -> UIViewController? {
        var n = next
        while n != nil {
            if n is UIViewController {
                return n as? UIViewController
            }
            n = n?.next
        }
        return nil
    }
    func currentViewController(type:AnyClass = UIViewController.self) -> UIViewController? {
        var n = next
        while n != nil {
            if n!.isKind(of: type) {
                return n as? UIViewController
            }
            n = n?.next
        }
        return nil
    }
    func currentTabBarController() -> UITabBarController? {
        var n = next
        while n != nil {
            if n is UINavigationController {
                return n as? UITabBarController
            }
            n = n?.next
        }
        return nil
    }
    func currentCell() -> UITableViewCell? {
        var n = next
        while n != nil {
            if n is UITableViewCell {
                return n as? UITableViewCell
            }
            n = n?.next
        }
        return nil
    }

    func currentTableview() -> UITableView? {
        var n = next
        while n != nil {
            if n is UITableView {
                return n as? UITableView
            }
            n = n?.next
        }
        return nil
    }

    func currentItem() -> UICollectionViewCell? {
        var n = next
        while n != nil {
            if n is UICollectionViewCell {
                return n as? UICollectionViewCell
            }
            n = n?.next
        }
        return nil
    }

     func setCorner(corner: CGFloat) {
        self.layer.maskedCorners = [.layerMinXMinYCorner,.layerMinXMaxYCorner,.layerMaxXMinYCorner,.layerMaxXMaxYCorner]
        self.layer.cornerRadius = corner
        self.layer.masksToBounds = true
    }

    func setCorner(corner: CGFloat, maskedCorners: CACornerMask) {
        self.layer.cornerRadius = corner
        self.layer.maskedCorners = maskedCorners
        self.layer.masksToBounds = true
    }

    func setBorder(width: CGFloat, color: CGColor) {
        self.layer.borderWidth = width
        self.layer.borderColor = color
    }

    func setShadow() {
        self.layer.shadowOffset = CGSize.init(width: 0, height: 0)
        self.layer.shadowRadius = 10
        self.layer.shadowColor = UIColor.lightGray.cgColor
        self.layer.shadowOpacity = 0.3
        self.layer.masksToBounds = false

    }

    func setShadow(offset: CGSize, radius: Float, color: UIColor, opacity: Float) {
        self.layer.shadowOffset = offset
        self.layer.shadowRadius = CGFloat(radius)
        self.layer.shadowColor = color.cgColor
        self.layer.shadowOpacity = opacity
        self.layer.masksToBounds = false

    }

    class func heightForScale(scaleSize: CGSize, width: CGFloat) -> CGFloat {
        return scaleSize.height/scaleSize.width*width
    }
    class func widthForScale(scaleSize: CGSize, height: CGFloat) -> CGFloat {
        return scaleSize.width/scaleSize.height*height
    }
}

// MARK: UIView 快照
public extension UIView {
    
    func addDottedBorder(color: UIColor, lineWidth: CGFloat, lineDashPattern: [NSNumber]) {
        let borderLayer = CAShapeLayer()
        borderLayer.strokeColor = color.cgColor
        borderLayer.lineWidth = lineWidth
        borderLayer.lineDashPattern = lineDashPattern
        borderLayer.frame = bounds
        borderLayer.fillColor = nil
        borderLayer.path = UIBezierPath(rect: bounds).cgPath
        layer.addSublayer(borderLayer)
    }

    var snapshotImage: UIImage? {
        return snapshot()
    }

    func snapshot(rect: CGRect = CGRect.zero, scale: CGFloat = UIScreen.main.scale) -> UIImage? {
        var snapRect = rect
        if __CGSizeEqualToSize(rect.size, CGSize.zero) {
            snapRect = calculateSnapshotRect()
        }
        UIGraphicsBeginImageContextWithOptions(snapRect.size, false, scale)
        defer {
            UIGraphicsEndImageContext()
        }
        self.drawHierarchy(in: snapRect, afterScreenUpdates: false)
        return UIGraphicsGetImageFromCurrentImageContext()
    }

    // 计算UIView所显示内容Rect
    func calculateSnapshotRect() -> CGRect {
        var targetRect = self.bounds
        if let scrollView = self as? UIScrollView {
            let contentInset = scrollView.contentInset
            let contentSize = scrollView.contentSize

            targetRect.origin.x = contentInset.left
            targetRect.origin.y = contentInset.top
            targetRect.size.width = targetRect.size.width  - contentInset.left - contentInset.right > contentSize.width ? targetRect.size.width  - contentInset.left - contentInset.right : contentSize.width
            targetRect.size.height = targetRect.size.height - contentInset.top - contentInset.bottom > contentSize.height ? targetRect.size.height  - contentInset.top - contentInset.bottom : contentSize.height
        }
        return targetRect
    }

}
