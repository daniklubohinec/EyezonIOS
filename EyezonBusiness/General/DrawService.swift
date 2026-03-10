//
//  DrawService.swift
//  EyezonBusiness
//
//  Created by Denis Borodavchenko on 16.01.2021.
//  Copyright © 2021 Eyezon. All rights reserved.
//

import Foundation

class DrawView: UIView {
    fileprivate enum Constants {
        static let drawingDelay: Int = 5000
        static let refreshDelay = 2
        static let videoWidth = 640
        static let videoHeight = 480
        static let aspectRatio: Float = Float(videoHeight) / Float(videoWidth)
        static let floatHalf: Float = 0.5
        static let floatOne: Float = 1.0
        static let intTwo = 2
    }
    
    fileprivate var screenWidth: CGFloat {
        UIScreen.main.bounds.width
    }
    fileprivate var streamScreenHeight: CGFloat {
        frame.height
    }
    fileprivate var streamScreenWidth: Int {
        Int(Float(streamScreenHeight) * Constants.aspectRatio)
    }
    fileprivate var offset: Float {
        ((Float(streamScreenWidth) / Float(UIScreen.main.bounds.width)) - Constants.floatOne) / Float(Constants.intTwo)
    }
    fileprivate var multiplier: Float {
        Constants.floatHalf / (Constants.floatHalf - offset)
    }
    
    override func draw(_ rect: CGRect) { }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    private func genPath(points: [DrawPoint], path: inout UIBezierPath) {
        points.enumerated().forEach { (element) in
            let point = element.element
            let percentX = point.x
            let percentY = point.y
            
            if percentX > 100 || percentY > 100 {
                return
            }
            let currentAbsolute = getAbsolute(percentX: percentX, percentY: percentY)
            
            if point.isSkip {
                return
            }
            let previousPoint = element.offset != 0 ? points[element.offset - 1] : nil
            if previousPoint == nil || previousPoint?.isSkip ?? false {
                path.move(to: .init(x: CGFloat(currentAbsolute.absoluteX), y: CGFloat(currentAbsolute.absoluteY)))
                path.addLine(to: .init(x: CGFloat(currentAbsolute.absoluteX), y: CGFloat(currentAbsolute.absoluteY)))
                return
            }
            let previousAbsolute = getAbsolute(percentX: previousPoint?.x ?? 0.0, percentY: previousPoint?.y ?? 0.0)
            let mid = midPoint(.init(x: CGFloat(currentAbsolute.absoluteX), y: CGFloat(currentAbsolute.absoluteY)),
                               p2: .init(x: CGFloat(previousAbsolute.absoluteX), y: CGFloat(previousAbsolute.absoluteY)))
            path.move(to: .init(x: CGFloat(previousAbsolute.absoluteX), y: CGFloat(previousAbsolute.absoluteY)))
            path.addQuadCurve(to: .init(x: CGFloat(currentAbsolute.absoluteX), y: CGFloat(currentAbsolute.absoluteY)), controlPoint: mid)
        }
    }
    
    private func genShape(_ path: CGPath) -> CAShapeLayer {
        let shapeLayer = CAShapeLayer()
        shapeLayer.path = path
        shapeLayer.lineCap = .round
        shapeLayer.lineJoin = .round
        shapeLayer.lineWidth = 6
        shapeLayer.strokeColor = UIColor.white.cgColor
        shapeLayer.miterLimit = 2.0
        shapeLayer.allowsEdgeAntialiasing = true
        shapeLayer.edgeAntialiasingMask = [.layerBottomEdge, .layerLeftEdge, .layerRightEdge, .layerTopEdge]
        return shapeLayer
    }
    
    private func genAnimation(isStart: Bool = false) -> CABasicAnimation {
        if isStart {
            let animation = CABasicAnimation(keyPath: "strokeStart")
            animation.fromValue = 0.3
            animation.duration = 0.5
            return animation
        }
        let animation = CABasicAnimation(keyPath: "strokeEnd")
        animation.fromValue = 0
        animation.duration = 0.5
        return animation
    }
    
    func draw(_ points: [DrawPoint]) {
        guard !points.isEmpty else {
            return
        }
        var path = UIBezierPath()
        genPath(points: points, path: &path)
        
        let shapeLayer = genShape(path.cgPath)
        layer.addSublayer(shapeLayer)
        
        var animation = genAnimation()
        shapeLayer.add(animation, forKey: "strokeEndAnimation")
        shapeLayer.strokeEnd = 1.0
        
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(Constants.drawingDelay)) {
            animation = self.genAnimation(isStart: true)
            shapeLayer.add(animation, forKey: "strokeStartAnimation")
            shapeLayer.strokeStart = 1.0
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                shapeLayer.removeFromSuperlayer()
            }
        }
    }
    
    private func midPoint(_ p: CGPoint, p2: CGPoint) -> CGPoint {
        return CGPoint(x: (p.x + p2.x) * 0.5, y: (p.y + p2.y) * 0.5)
    }
    
    private func getAbsolute(percentX: Float, percentY: Float) -> (absoluteX: Float, absoluteY: Float) {
        let absoluteX = percentX * Float(streamScreenWidth) / 100
        let absoluteY = percentY * Float(streamScreenHeight) / 100
        return (absoluteX, absoluteY)
    }
}

final class DrawService {
    fileprivate enum Constants {
        static let drawingDelay: Double = 5000.0
    }
    
    var points: [DrawPoint] = []
    weak var view: DrawView?
    
    init(drawView: DrawView) {
        view = drawView
    }
    
    func beginDraw() {
        points.removeAll { Date().currentTimeMillis() - Date(timeIntervalSince1970: $0.creatingTime).currentTimeMillis() > Int64(Constants.drawingDelay) }
        view?.draw(points)
        logEvents(ActionShowDrawing)
    }
    
    func addPoints(points: [DrawPoint]) {
        self.points.append(contentsOf: points)
    }
    
    private func addPoint(_ point: DrawPoint) {
        self.points.append(point)
    }
    
    private func addSkipPoint() {
        addPoint(.init(x: .zero, y: .zero, creatingTime: Date().timeIntervalSince1970, isSkip: true))
    }
}
