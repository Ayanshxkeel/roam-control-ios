import Foundation
@main struct BannerSwipeTests {
 static func main() {
  assert(BannerSwipe.shouldDismiss(x: 0, y: -60, predictedY: -70))
  assert(BannerSwipe.shouldDismiss(x: 5, y: -15, predictedY: -180))
  for (x,y,p) in [(0.0,20.0,80.0),(100,-40,-150),(0,-8,-200),(0,-25,-30)] {
   assert(!BannerSwipe.shouldDismiss(x: x, y: y, predictedY: p))
  }
  assert(!BannerSwipe.shouldDismiss(x: .nan, y: -60, predictedY: -100))
  assert(BannerSwipe.dragOffset(y: 30) == 0)
  assert(BannerSwipe.dragOffset(y: -45) == -45)
  assert(BannerSwipe.dragOffset(y: -.infinity) == 0)
  assert(BannerSwipe.exitOffset(height: 320) < -320, "Tall notices must slide completely out")
  assert(BannerSwipe.exitOffset(height: 40) < -40)
  assert(BannerSwipe.exitOffset(height: .nan).isFinite)
  print("PASS: upward swipe/flick dismissal, horizontal/downward rejection, measured-height exits and invalid input handling")
 }
}
