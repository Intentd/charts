# Contributing to Intentd Helm Charts

We welcome contributions to our Helm charts repository! Please follow these guidelines to ensure a smooth collaboration process.

## Development Workflow

### 1. Create a Feature Branch

```bash
git checkout -b feature/your-feature-name
# or
git checkout -b fix/your-bug-fix
```

**Branch Naming Convention:**
- `feature/`: For new chart additions or enhancements
- `fix/`: For bug fixes
- `docs/`: For documentation improvements

### 2. Development Guidelines

1. **Chart Structure**:
   - Follow the existing directory structure
   - Each chart must have:
     - Complete `Chart.yaml`
     - Default `values.yaml`
     - README.md with usage instructions
     - Templates in `templates/` directory

2. **Versioning**:
   - Increment chart version in `Chart.yaml` according to [SemVer](https://semver.org/)
   - For dependent chart updates, use the `>=` version constraint syntax

3. **Testing**:
   ```bash
   # Lint your chart
   helm lint charts/<your-chart>
   
   # Dry-run installation
   helm template test ./charts/<your-chart> --values ./charts/<your-chart>/values.yaml
   ```

### 3. Commit Your Changes

```bash
git add .
git commit -m "feat(chart-name): brief description of changes"
```

**Commit Message Format:**
```
type(scope): description
```

Types:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `chore`: Maintenance tasks

### 4. Push and Create a Pull Request

```bash
git push origin your-branch-name
```

Then create a PR targeting the `main` branch:

1. Go to the repository on GitHub
2. Click "New Pull Request"
3. Select `main` as the base branch
4. Select your feature branch as the compare branch
5. Fill in the PR template:

```markdown
## Description
<!-- Describe your changes in detail -->

## Related Issues
<!-- List any related issues here (e.g., Fixes #123) -->

## Checklist
- [ ] Chart version updated in Chart.yaml
- [ ] Documentation updated
- [ ] Chart linted with `helm lint`
- [ ] Successfully tested in a local environment
```

## PR Review Process

1. Automated checks will run:
   - Helm linting
   - YAML validation
   - Documentation checks

2. A maintainer will:
   - Review your changes
   - Provide feedback if needed
   - Approve and merge when ready

## Code Standards

1. **YAML Formatting**:
   - 2 space indentation
   - Alphabetical ordering of keys where possible

2. **Chart Requirements**:
   - All values must have descriptions
   - Required values should be explicitly marked
   - Sensitive values must be in `secret.yaml` templates

3. **Documentation**:
   - Each chart must include:
     - Installation instructions
     - Configuration options
     - Example values file
     - Upgrade notes if applicable

## Getting Help

For questions about the contribution process:
- Join our #helm-charts Slack channel
- Attend our weekly maintainer office hours (Wednesdays 2-3pm UTC)
- Open a GitHub issue with the "question" label