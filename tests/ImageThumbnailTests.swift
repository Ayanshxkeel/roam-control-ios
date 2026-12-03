import Foundation
import ImageIO
import CoreGraphics
@main struct ImageThumbnailTests {
 static func main() {
  assert(ImageThumbnail.make(Data()) == nil)
  assert(ImageThumbnail.make(Data("not an image".utf8)) == nil)
  let context = CGContext(data: nil, width: 2048, height: 1024, bitsPerComponent: 8, bytesPerRow: 2048*4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  context.setFillColor(CGColor(gray: 0.7, alpha: 1)); context.fill(CGRect(x: 0, y: 0, width: 2048, height: 1024))
  let data = NSMutableData()
  let destination = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil)!
  CGImageDestinationAddImage(destination, context.makeImage()!, nil)
  assert(CGImageDestinationFinalize(destination))
  let image = ImageThumbnail.make(data as Data)!
  assert(image.width <= 128 && image.height <= 128 && image.width == image.height*2)
  assert(ImageThumbnail.make(data as Data, maximum: 0) == nil)
  let rotated = NSMutableData()
  let jpeg = CGImageDestinationCreateWithData(rotated, "public.jpeg" as CFString, 1, nil)!
  CGImageDestinationAddImage(jpeg, context.makeImage()!, [kCGImagePropertyOrientation: 6] as CFDictionary)
  assert(CGImageDestinationFinalize(jpeg))
  let oriented = ImageThumbnail.make(rotated as Data)!
  assert(oriented.height > oriented.width && oriented.height <= 128)
  print("PASS: invalid image rejection, bounded decoding and EXIF orientation")
 }
}
