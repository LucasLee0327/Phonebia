import SwiftUI
import UIKit

public struct AnimatedMediaView: UIViewRepresentable {
    public let item: CustomMediaItem
    public var contentMode: UIView.ContentMode = .scaleAspectFill

    public init(item: CustomMediaItem, contentMode: UIView.ContentMode = .scaleAspectFill) {
        self.item = item
        self.contentMode = contentMode
    }

    public func makeUIView(context: Context) -> UIImageView {
        let imageView = UIImageView()
        imageView.contentMode = contentMode
        imageView.clipsToBounds = true
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return imageView
    }

    public func updateUIView(_ uiView: UIImageView, context: Context) {
        uiView.contentMode = contentMode
        uiView.image = CustomMediaManager.loadAnimatedUIImage(for: item)
    }
}
