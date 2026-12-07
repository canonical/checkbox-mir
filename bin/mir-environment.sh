#!/bin/bash

# Work around warped image across Intel/Nvidia GPUs
# https://github.com/canonical/mir/pull/4958
configure_mir_environment() {
    local card driver output render_node
    local has_i915_output=false nvidia_render_node=

    for card in /sys/class/drm/card[0-9]*; do
        [[ "${card##*/}" =~ ^card[0-9]+$ ]] || continue
        [[ -e "$card/device/driver" ]] || continue
        driver=$(basename "$(readlink -f "$card/device/driver")")

        case "$driver" in
            nvidia)
                for render_node in "$card"/device/drm/renderD*; do
                    [[ -e "$render_node" ]] || continue
                    nvidia_render_node="/dev/dri/${render_node##*/}"
                    break
                done
                ;;
            i915)
                for output in "$card"-*; do
                    [[ -f "$output/status" ]] || continue
                    [[ "$(<"$output/status")" == connected ]] || continue

                    has_i915_output=true
                    break
                done
                ;;
        esac
    done

    if [[ "$has_i915_output" == true && -n "$nvidia_render_node" ]]; then
        export MIR_PIN_COMPOSITING_TO="$nvidia_render_node"
    fi
}

configure_mir_environment
unset -f configure_mir_environment
