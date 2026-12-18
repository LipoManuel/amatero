-- Ρόλοι Amatero για τα μέλη των σωματείων (το επίπεδο μέσα στο σωματείο είναι στο club_members.level).
alter type public.app_role add value if not exists 'player';
alter type public.app_role add value if not exists 'coach';
