/// Usuário logado no Supabase Auth.
class AppUser {
  const AppUser({required this.id, required this.email});

  final String id;
  final String email;
}
