import QtQuick

import "root:/services" as Services

// An accent that travels and settles on its own pace (a sliding indicator), where
// Anim would ease it by the clock. Same motion kill-switch as Anim.
SmoothedAnimation {
    property int speed: Services.Sizes.msStandard

    duration: Services.Sizes.motion ? speed : 0
}
