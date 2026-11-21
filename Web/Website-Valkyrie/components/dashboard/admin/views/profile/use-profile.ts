import React from 'react';
import { useAdmin } from '../../context/admin-context';

export function useProfile() {
    const { session, isOwnerUser } = useAdmin();

    const [activities, setActivities] = React.useState<any[]>([]);
    const [isLoadingActivities, setIsLoadingActivities] = React.useState(true);
    const [userProfile, setUserProfile] = React.useState<any>(null);

    const effectiveRole: string = isOwnerUser
        ? 'owner'
        : (session?.user as any)?.role || userProfile?.role || 'user';

    const fetchUserData = async () => {
        try {
            const activitiesRes = await fetch('/api/user/activities');
            if (activitiesRes.ok) {
                const data = await activitiesRes.json();
                setActivities(data);
            }

            const profileRes = await fetch('/api/user/profile');
            if (profileRes.ok) {
                const data = await profileRes.json();
                setUserProfile(data);
            }
        } catch (err) {
            console.error('Failed to fetch data', err);
        } finally {
            setIsLoadingActivities(false);
        }
    };

    React.useEffect(() => {
        fetchUserData();
    }, []);

    return {
        activities,
        setActivities,
        isLoadingActivities,
        setIsLoadingActivities,
        userProfile,
        setUserProfile,
        effectiveRole,
        fetchUserData,
    };
}

export type ProfileController = ReturnType<typeof useProfile>;
