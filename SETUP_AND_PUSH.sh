#!/bin/bash
#
# FINAL SETUP: Instructions to push nanomotif-integration to GitHub
#
# This script provides all the commands needed to push your repository
# to GitHub and create a public repository for the project.

set -e

echo "╔════════════════════════════════════════════════════════════════════╗"
echo "║  NANOMOTIF-INTEGRATION GITHUB SETUP                               ║"
echo "║  Repository Ready for GitHub Push                                 ║"
echo "╚════════════════════════════════════════════════════════════════════╝"
echo ""

# Show repository status
echo "📊 REPOSITORY STATUS"
echo "─────────────────────────────────────────────────────────────────────"
cd /home/jonyb/python_folder/nanomotif_integration

COMMIT_COUNT=$(git rev-list --count HEAD)
REPO_SIZE=$(du -sh . | cut -f1)

echo "Location:                /home/jonyb/python_folder/nanomotif_integration"
echo "Total commits:           $COMMIT_COUNT"
echo "Repository size:         $REPO_SIZE"
echo "Branch:                  $(git rev-parse --abbrev-ref HEAD)"
echo ""

# List recent commits
echo "📝 RECENT COMMITS"
echo "─────────────────────────────────────────────────────────────────────"
git log --oneline -5
echo ""

# Show project structure
echo "📁 PROJECT STRUCTURE"
echo "─────────────────────────────────────────────────────────────────────"
cat << 'EOF'
nanomotif-integration/
├── extract_methylation_sites.py          [Python script - core extraction]
├── batch_extract_methylation.sh          [Bash script - batch processor]
├── modules/
│   └── local/nanomotif/
│       ├── main.nf                       [Nextflow process]
│       └── environment.yml               [Conda environment]
├── conf/
│   ├── methylation_preprocessing.config
│   ├── test_comparison_with_nanomotif.config
│   └── test_comparison_no_nanomotif.config
├── nf-core-mag-integration/
│   ├── workflows/mag.nf                  [Modified nf-core/mag workflow]
│   ├── nextflow/nextflow.config          [Extended configuration]
│   ├── README.md                         [Integration overview]
│   ├── INTEGRATION_INSTRUCTIONS.md       [How-to guide]
│   ├── DETAILED_CHANGES.md               [Change documentation]
│   └── CHANGES_SUMMARY.sh                [Quick reference]
├── evaluation/
│   └── EVALUATION_GUIDE.md               [Testing methodology]
├── QUICK_START.md                        [Portuguese quick guide]
├── METHYLATION_EXTRACTION_GUIDE.md       [Technical details]
├── INDEX.md                              [Project index]
├── README.md                             [Main documentation]
├── GITHUB_PUSH_INSTRUCTIONS.md           [Push instructions]
└── .gitignore                            [Git ignore rules]
EOF
echo ""

# Step 1: Setup Instructions
echo "🚀 SETUP INSTRUCTIONS"
echo "─────────────────────────────────────────────────────────────────────"
echo ""
echo "STEP 1: Create Repository on GitHub"
echo "  1. Go to https://github.com/new"
echo "  2. Repository name: nanomotif-integration"
echo "  3. Description: Seamless integration of nanomotif with nf-core/mag"
echo "  4. Visibility: Public (recommended for scientific reproducibility)"
echo "  5. DO NOT initialize with README, .gitignore, or license"
echo "  6. Click 'Create repository'"
echo ""

echo "STEP 2: Get Your Repository URL"
echo "  • Copy the HTTPS URL (recommended):"
echo "    https://github.com/YOUR_USERNAME/nanomotif-integration.git"
echo ""
echo "  OR SSH URL (if SSH is configured):"
echo "    git@github.com:YOUR_USERNAME/nanomotif-integration.git"
echo ""

# Step 2: Push commands
echo "STEP 3: Push to GitHub"
echo "  Run these commands in your terminal:"
echo ""
echo "  cd /home/jonyb/python_folder/nanomotif_integration"
echo ""
echo "  # Add remote (replace URL with yours)"
echo "  git remote add origin https://github.com/YOUR_USERNAME/nanomotif-integration.git"
echo ""
echo "  # Verify remote"
echo "  git remote -v"
echo ""
echo "  # Push to GitHub"
echo "  git branch -M main"
echo "  git push -u origin main"
echo ""

# Optional: detailed push script
echo "─────────────────────────────────────────────────────────────────────"
echo ""
echo "💡 AUTOMATIC PUSH SCRIPT"
echo "─────────────────────────────────────────────────────────────────────"
echo ""
cat > /tmp/push_to_github.sh << 'SCRIPT'
#!/bin/bash

echo "Enter your GitHub username: "
read GITHUB_USER

REPO_URL="https://github.com/$GITHUB_USER/nanomotif-integration.git"

echo "Using repository: $REPO_URL"
echo ""

cd /home/jonyb/python_folder/nanomotif_integration

echo "✓ Adding remote..."
git remote add origin "$REPO_URL" 2>/dev/null || git remote set-url origin "$REPO_URL"

echo "✓ Renaming branch to main..."
git branch -M main

echo "✓ Pushing to GitHub (this may take a moment)..."
git push -u origin main

echo ""
echo "✅ Push complete!"
echo ""
echo "Your repository is now available at:"
echo "  https://github.com/$GITHUB_USER/nanomotif-integration"
echo ""
echo "💡 Next steps:"
echo "  1. Visit the repository URL above"
echo "  2. Add a description and topics (nanopore, methylation, nextflow, etc)"
echo "  3. Share the repository with collaborators"
echo ""
SCRIPT

echo "Save and run this script:"
echo "  cat > push_to_github.sh << 'EOF'"
echo "  # [copy content above]"
echo "  chmod +x push_to_github.sh"
echo "  ./push_to_github.sh"
echo ""

# Verification
echo "─────────────────────────────────────────────────────────────────────"
echo ""
echo "✅ VERIFICATION CHECKLIST"
echo "─────────────────────────────────────────────────────────────────────"
echo ""
echo "Before pushing, verify your project is complete:"
echo ""
echo "  ☐ All 11 commits are in git log"
echo "  ☐ No untracked files (git status should be clean)"
echo "  ☐ All documentation is included"
echo "  ☐ .gitignore is properly configured"
echo "  ☐ GitHub account credentials are ready"
echo ""
echo "Check status:"
echo "  git status"
echo "  git log --oneline"
echo ""

# Current status check
echo "─────────────────────────────────────────────────────────────────────"
echo ""
echo "🔍 CURRENT STATUS"
echo "─────────────────────────────────────────────────────────────────────"
echo ""

if git status --short | grep -q .; then
    echo "⚠️  Warning: There are uncommitted changes!"
    echo ""
    git status --short
    echo ""
else
    echo "✅ Repository is clean (no uncommitted changes)"
fi

if git remote | grep -q origin; then
    echo "✅ Remote already configured: $(git remote get-url origin)"
else
    echo "⚠️  Remote 'origin' not yet configured (will be set when pushing)"
fi

echo ""
echo "─────────────────────────────────────────────────────────────────────"
echo ""
echo "📚 DOCUMENTATION"
echo "─────────────────────────────────────────────────────────────────────"
echo ""
echo "Key documentation files in this repository:"
echo ""
echo "  • README.md                          - Main project documentation"
echo "  • QUICK_START.md                     - 5-step quick start guide (PT)"
echo "  • METHYLATION_EXTRACTION_GUIDE.md    - Technical extraction guide"
echo "  • nf-core-mag-integration/           - Integration documentation"
echo "  • evaluation/EVALUATION_GUIDE.md     - Testing methodology"
echo ""
echo "After pushing to GitHub, these will be visible at:"
echo "  https://github.com/YOUR_USERNAME/nanomotif-integration"
echo ""

# Final instructions
echo "═════════════════════════════════════════════════════════════════════"
echo ""
echo "🎉 READY TO PUSH!"
echo ""
echo "Your nanomotif-integration repository is ready for GitHub."
echo ""
echo "To push now, run:"
echo ""
echo "  cd /home/jonyb/python_folder/nanomotif_integration"
echo "  git remote add origin https://github.com/YOUR_USERNAME/nanomotif-integration.git"
echo "  git branch -M main"
echo "  git push -u origin main"
echo ""
echo "═════════════════════════════════════════════════════════════════════"
