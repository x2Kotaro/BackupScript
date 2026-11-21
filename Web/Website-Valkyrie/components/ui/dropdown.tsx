'use client'

/**
 * Dropdown — a hand-rolled, dependency-free select.
 *
 * Replaces the native <select> elements across the site. Built as an ARIA
 * listbox so it can be styled and animated freely while keeping keyboard
 * behaviour close to a real <select>: type-ahead, arrow / Home / End
 * navigation, Enter / Space to choose, Esc to dismiss, click-outside to close,
 * and auto-flip when there isn't room below.
 *
 * Colours resolve from the same CSS custom properties the admin shell defines
 * (--bg-background, --border-color, --text-primary …) with hard fallbacks so
 * the component also looks right on pages that don't declare those tokens.
 */

import * as React from 'react'
import { Check, ChevronDown } from 'lucide-react'

import { cn } from '@/lib/utils'

export interface DropdownOption {
  value: string
  label: React.ReactNode
  /** Plain-text form of `label`, used for type-ahead when `label` is a node. */
  searchText?: string
  disabled?: boolean
  icon?: React.ReactNode
}

export interface DropdownProps {
  options: DropdownOption[]
  /** Controlled value. Omit for uncontrolled use with `defaultValue`. */
  value?: string
  defaultValue?: string
  onChange?: (value: string) => void
  placeholder?: React.ReactNode
  disabled?: boolean
  /** Renders a hidden <input> so the control participates in <form> submits. */
  name?: string
  required?: boolean
  leadingIcon?: React.ReactNode
  size?: 'sm' | 'md'
  /** Stretch the control to fill its container instead of sizing to content. */
  fullWidth?: boolean
  /** Horizontal edge the menu aligns to. */
  align?: 'start' | 'end'
  /** Extra classes for the trigger button. */
  className?: string
  /** Extra classes for the popup menu. */
  menuClassName?: string
  id?: string
  'aria-label'?: string
  'aria-labelledby'?: string
}

const sizeClasses: Record<NonNullable<DropdownProps['size']>, string> = {
  sm: 'py-1.5 px-3 text-xs gap-1.5',
  md: 'py-2.5 px-3 text-sm gap-2',
}

function optionText(o: DropdownOption): string {
  if (o.searchText) return o.searchText
  if (typeof o.label === 'string' || typeof o.label === 'number') return String(o.label)
  return o.value
}

export function Dropdown({
  options,
  value: valueProp,
  defaultValue,
  onChange,
  placeholder = 'Select…',
  disabled = false,
  name,
  required = false,
  leadingIcon,
  size = 'md',
  fullWidth = false,
  align = 'start',
  className,
  menuClassName,
  id,
  'aria-label': ariaLabel,
  'aria-labelledby': ariaLabelledby,
}: DropdownProps) {
  const isControlled = valueProp !== undefined
  const [internalValue, setInternalValue] = React.useState(defaultValue ?? '')
  const value = isControlled ? valueProp : internalValue

  const [open, setOpen] = React.useState(false)
  const [flipUp, setFlipUp] = React.useState(false)
  const [activeIndex, setActiveIndex] = React.useState(-1)

  const rootRef = React.useRef<HTMLDivElement>(null)
  const triggerRef = React.useRef<HTMLButtonElement>(null)
  const listRef = React.useRef<HTMLUListElement>(null)
  const typeahead = React.useRef({ buffer: '', timer: 0 as unknown as ReturnType<typeof setTimeout> })

  const selectedIndex = options.findIndex((o) => o.value === value)
  const selected = selectedIndex >= 0 ? options[selectedIndex] : undefined

  const commit = React.useCallback(
    (next: string) => {
      if (!isControlled) setInternalValue(next)
      onChange?.(next)
    },
    [isControlled, onChange],
  )

  const close = React.useCallback((focusTrigger = true) => {
    setOpen(false)
    setActiveIndex(-1)
    if (focusTrigger) triggerRef.current?.focus()
  }, [])

  const openMenu = React.useCallback(() => {
    if (disabled) return
    // Flip the menu upward when the space below is tight.
    const rect = triggerRef.current?.getBoundingClientRect()
    if (rect) {
      const below = window.innerHeight - rect.bottom
      setFlipUp(below < 280 && rect.top > below)
    }
    setActiveIndex(selectedIndex >= 0 ? selectedIndex : firstEnabled(options))
    setOpen(true)
  }, [disabled, options, selectedIndex])

  // Close on outside pointer / on scroll of an ancestor.
  React.useEffect(() => {
    if (!open) return
    const onPointerDown = (e: PointerEvent) => {
      if (!rootRef.current?.contains(e.target as Node)) close(false)
    }
    document.addEventListener('pointerdown', onPointerDown, true)
    return () => document.removeEventListener('pointerdown', onPointerDown, true)
  }, [open, close])

  // Keep the active option scrolled into view.
  React.useEffect(() => {
    if (!open || activeIndex < 0) return
    const node = listRef.current?.children[activeIndex] as HTMLElement | undefined
    node?.scrollIntoView({ block: 'nearest' })
  }, [open, activeIndex])

  const moveActive = (dir: 1 | -1) => {
    setActiveIndex((cur) => {
      const len = options.length
      let i = cur
      for (let step = 0; step < len; step++) {
        i = (i + dir + len) % len
        if (!options[i]?.disabled) return i
      }
      return cur
    })
  }

  const onTypeahead = (char: string) => {
    clearTimeout(typeahead.current.timer)
    typeahead.current.buffer += char.toLowerCase()
    typeahead.current.timer = setTimeout(() => (typeahead.current.buffer = ''), 500)
    const buf = typeahead.current.buffer
    const start = (open ? activeIndex : selectedIndex) + 1
    for (let k = 0; k < options.length; k++) {
      const idx = (start + k) % options.length
      const o = options[idx]
      if (!o.disabled && optionText(o).toLowerCase().startsWith(buf)) {
        if (open) setActiveIndex(idx)
        else commit(o.value)
        return
      }
    }
  }

  const onKeyDown = (e: React.KeyboardEvent) => {
    if (disabled) return
    if (!open) {
      if (['ArrowDown', 'ArrowUp', 'Enter', ' '].includes(e.key)) {
        e.preventDefault()
        openMenu()
      } else if (e.key.length === 1) {
        onTypeahead(e.key)
      }
      return
    }
    switch (e.key) {
      case 'ArrowDown':
        e.preventDefault()
        moveActive(1)
        break
      case 'ArrowUp':
        e.preventDefault()
        moveActive(-1)
        break
      case 'Home':
        e.preventDefault()
        setActiveIndex(firstEnabled(options))
        break
      case 'End':
        e.preventDefault()
        setActiveIndex(lastEnabled(options))
        break
      case 'Enter':
      case ' ':
        e.preventDefault()
        if (activeIndex >= 0 && !options[activeIndex]?.disabled) {
          commit(options[activeIndex].value)
          close()
        }
        break
      case 'Escape':
        e.preventDefault()
        close()
        break
      case 'Tab':
        close(false)
        break
      default:
        if (e.key.length === 1) onTypeahead(e.key)
    }
  }

  const listboxId = id ? `${id}-listbox` : undefined

  return (
    <div ref={rootRef} className={cn('relative inline-block', fullWidth && 'w-full')}>
      {name !== undefined && (
        <input type="hidden" name={name} value={value} required={required} />
      )}

      <button
        ref={triggerRef}
        type="button"
        id={id}
        role="combobox"
        aria-haspopup="listbox"
        aria-expanded={open}
        aria-controls={listboxId}
        aria-label={ariaLabel}
        aria-labelledby={ariaLabelledby}
        disabled={disabled}
        onClick={() => (open ? close(false) : openMenu())}
        onKeyDown={onKeyDown}
        className={cn(
          'flex w-full items-center justify-between rounded-lg border bg-[var(--bg-background,#121417)] font-medium text-[var(--text-primary,#e4e4e7)] transition-colors',
          'border-[var(--border-color,#27272a)] hover:border-[var(--bo-focus-border,rgba(255,255,255,0.25))]',
          'focus:outline-none focus-visible:border-[var(--bo-focus-border,rgba(255,255,255,0.55))]',
          'disabled:cursor-not-allowed disabled:opacity-40',
          open && 'border-[var(--bo-focus-border,rgba(255,255,255,0.55))]',
          sizeClasses[size],
          className,
        )}
      >
        <span className="flex min-w-0 flex-1 items-center gap-2">
          {leadingIcon && (
            <span className="shrink-0 text-[var(--text-secondary,#a1a1aa)]">{leadingIcon}</span>
          )}
          <span
            className={cn(
              'truncate text-left',
              !selected && 'text-[var(--text-secondary,#a1a1aa)]',
            )}
          >
            {selected ? selected.label : placeholder}
          </span>
        </span>
        <ChevronDown
          className={cn(
            'ml-1 h-4 w-4 shrink-0 text-[var(--text-secondary,#a1a1aa)] transition-transform duration-200',
            open && 'rotate-180',
          )}
        />
      </button>

      {open && (
        <ul
          ref={listRef}
          id={listboxId}
          role="listbox"
          tabIndex={-1}
          aria-activedescendant={
            activeIndex >= 0 && id ? `${id}-opt-${activeIndex}` : undefined
          }
          className={cn(
            'absolute z-50 max-h-64 min-w-full overflow-y-auto rounded-lg border p-1 shadow-xl',
            'border-[var(--border-color,#27272a)] bg-[var(--bg-surface,#16181c)]',
            'animate-in fade-in-0 zoom-in-95 duration-100',
            align === 'end' ? 'right-0' : 'left-0',
            flipUp ? 'bottom-full mb-1.5' : 'top-full mt-1.5',
            menuClassName,
          )}
        >
          {options.length === 0 && (
            <li className="px-3 py-2 text-xs text-[var(--text-secondary,#a1a1aa)]">—</li>
          )}
          {options.map((o, i) => {
            const isSelected = o.value === value
            const isActive = i === activeIndex
            return (
              <li
                key={o.value + i}
                id={id ? `${id}-opt-${i}` : undefined}
                role="option"
                aria-selected={isSelected}
                aria-disabled={o.disabled || undefined}
                onMouseEnter={() => !o.disabled && setActiveIndex(i)}
                onClick={() => {
                  if (o.disabled) return
                  commit(o.value)
                  close()
                }}
                className={cn(
                  'flex cursor-pointer items-center gap-2 rounded-md px-2.5 py-2 text-sm',
                  'text-[var(--text-primary,#e4e4e7)]',
                  isActive && 'bg-[var(--bg-surface-hover,rgba(255,255,255,0.06))]',
                  o.disabled && 'cursor-not-allowed opacity-40',
                )}
              >
                {o.icon && <span className="shrink-0">{o.icon}</span>}
                <span className={cn('min-w-0 flex-1 truncate', isSelected && 'font-semibold')}>
                  {o.label}
                </span>
                {isSelected && <Check className="h-3.5 w-3.5 shrink-0" />}
              </li>
            )
          })}
        </ul>
      )}
    </div>
  )
}

function firstEnabled(options: DropdownOption[]): number {
  const i = options.findIndex((o) => !o.disabled)
  return i
}

function lastEnabled(options: DropdownOption[]): number {
  for (let i = options.length - 1; i >= 0; i--) if (!options[i].disabled) return i
  return -1
}

export default Dropdown
