// Months are keyed "YYYY-MM", so a plain string compare orders them.

const toKey = (d: Date) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;

export const currentMonthKey = () => toKey(new Date());

export const prevMonthKey = () => {
    const d = new Date();
    d.setDate(1);
    d.setMonth(d.getMonth() - 1);
    return toKey(d);
};
