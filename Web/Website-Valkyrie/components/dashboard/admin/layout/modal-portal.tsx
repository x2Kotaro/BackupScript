"use client"

import React from 'react';
import { createPortal } from 'react-dom';

export const ADMIN_MODAL_ROOT_ID = 'admin-modal-root';

/**
 * Renders a modal into the slot the shell keeps beside the page content.
 * The content wrapper animates with a CSS translate, and any translate makes
 * an element the containing block for `position: fixed` children — a modal
 * rendered inside it would cover only the scrolled content, not the screen.
 */
export function ModalPortal({ children }: { children: React.ReactNode }) {
    const [target, setTarget] = React.useState<HTMLElement | null>(null);

    React.useEffect(() => {
        setTarget(document.getElementById(ADMIN_MODAL_ROOT_ID));
    }, []);

    return target ? createPortal(children, target) : null;
}
