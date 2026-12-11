# GR8 motion system

The existing GoRouter authorization graph and stack behavior remain intact.
`gr8Route` selects visual transitions in one place. `Gr8Motion` defines
the shared platform policy: native Cupertino slide/parallax and interactive
back gesture for internal mobile pages (SDK timing); immediate destination
replacement with a six/eight logical pixel mobile/desktop content-only
entrance (210/180 ms); short, almost opaque desktop detail motion; and
110 ms card press/release at 97% scale. The existing ActivityPage retains its
bloc across query-section changes and uses one content transition, without
retaining the previous section in a separate animation cache. Reduced-motion requests suppress animations
and cover flights. Authentication, native media and document workspace routes
use no custom transition; business/authorization and playback logic remain
unchanged.

Version-scoped library covers share a Hero tag. A pending detail read carries
only the already visible cover artwork, not permissions, protected content or
lesson metadata. It still performs the same validated server read, and a
failed read removes the pending cover. The cover flight follows the route's
timing, rather than delaying navigation for a fixed 450 ms. Other routes
without a matching rendered cover use the normal page transition.

Card feedback applies to the shared GameCard. Standard Material controls
and modal/dialog animations retain their framework behavior for now; no
duplicate animation library or new dependency is introduced. An actual
installed-device visual check, interactive gesture check, and frame-time
profiling remain acceptance gates. No backend migration or deployment.


P11 candidate: cache the existing native player surface for its admitted
session; localize the visible watermark timer and honor reduced-motion for
watermark movement and control fades. No optical experiment is introduced.


Deep motion candidate: top-level destination routes are immediate and the
shared workspace animates only the content viewport (210 ms mobile/180 ms
desktop, 6/8 logical pixels, ease-out quartic). Avoid full-shell fades and
double activity-section motion. Native Cupertino pushed-detail gestures and
immediate media/authentication transitions remain. Installed visual/frame
acceptance is required; see [Deep performance](DEEP_PERFORMANCE.md).
