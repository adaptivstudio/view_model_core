---
layout: default
title: Contributing
---

# Contributing

Contributions are welcome! Here's how to get started.

---

## Development setup

1. **Clone the repository**

```bash
git clone https://github.com/adaptivstudio/view_model_core.git
cd view_model_core
```

2. **Install dependencies**

```bash
flutter pub get
```

3. **Run analysis**

```bash
dart analyze
```

4. **Run tests**

```bash
flutter test
```

---

## Making changes

### Branch naming

Use descriptive branch names:

- `feature/add-vm-lifecycle-hooks`
- `fix/scope-dispose-order`
- `docs/improve-api-reference`

### Code style

- Follow the existing code conventions (see `analysis_options.yaml`)
- Use `dart format` to format your code
- Run `dart analyze` with zero warnings before submitting

### Commit messages

Write clear, descriptive commit messages:

```
Add lifecycle hooks to ViewModel

ViewModels can now override onInit() and onDispose() to run
setup/teardown logic without overriding initState/dispose directly.
```

### Testing

- All new features must include tests
- Bug fixes should include a regression test
- Run the full test suite before pushing:

```bash
flutter test
```

---

## Pull request process

1. Fork the repository
2. Create a feature branch from `main`
3. Make your changes
4. Ensure all tests pass and analysis is clean
5. Push your branch and open a Pull Request
6. Fill in the PR description with:
   - What the change does
   - Why it's needed
   - Any breaking changes

### PR checklist

- [ ] `dart analyze` passes with no issues
- [ ] `dart format` applied
- [ ] All existing tests pass
- [ ] New tests added for new features
- [ ] Documentation updated if applicable
- [ ] No breaking changes (or clearly documented)

---

## Reporting issues

Open an issue on GitHub with:

- A clear title and description
- Steps to reproduce (for bugs)
- Expected vs actual behavior
- Flutter/Dart version info
- Minimal reproduction code if possible

---

## Architecture decisions

If you're proposing a significant change, open an issue first to discuss the approach. This helps avoid duplicated effort and ensures the change fits the project's goals.

The project prioritizes:

1. **Simplicity** — minimal surface area, no unnecessary abstractions
2. **Type safety** — leverage Dart's type system (sealed classes, generics)
3. **Testability** — everything should be easy to test in isolation
4. **No opinions** — provide primitives, not prescriptions
