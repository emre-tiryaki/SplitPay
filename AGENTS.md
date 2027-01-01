# Working in this repository

- This project uses Prompt Driven Development. Before changing behaviour, add or update a prompt in the matching topic folder under `prompts/` (one feature per file, listed in the folder's `README.md`) and commit it together with the code.
- Code, identifiers and comments are in English. UI copy and documentation are in Turkish.
- Money is always an `int` in minor units.
- Permissions live in `supabase/migrations`. `FakeRepository` in `test/` mirrors them; change both and extend both test suites.
