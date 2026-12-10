/**
 * StratoVector 52 — Static Marketing Website Interactivity
 *
 * EASY BRAND CUSTOMIZATION:
 * Update SITE_CONFIG below to update brand labels, contact email,
 * or the public GitHub repository link across the entire static website.
 */

const SITE_CONFIG = {
  brandName: 'StratoVector 52',
  brandPrefix: 'STRATO',
  brandMain: 'Vector 52',
  tagline: 'Platform & Cloud Systems',
  contactEmail: 'info@stratovector52.com',
  contactEndpoint: '/api/contact',
  repoUrl: 'https://github.com/bigjimnolan/stratovector52-web',
  linkedinUrl: 'https://www.linkedin.com/company/stratovector52',
};

const BUILD_CHAIN_STAGES = {
  full: {
    tag: 'TURNKEY CLOUD DELIVERY FOR YOUR APP',
    duration: 'Typical Project: 4–8 Weeks',
    title: 'Complete 0-to-1 Production Platform for Your Application',
    summary:
      'Whatever application your engineers are shipping, the workload is yours—we deliver the repeatable, hardened cloud platform underneath it: immutable containers, decoupled OIDC CI/CD, containerized Terraform IaC, automated TLS/DNS, and deterministic post-deploy verification.',
    deliverables: [
      'Zero-host-dependency Docker + Makefile local developer workflow wrapping your app',
      'Decoupled GitHub Actions or GitLab CI/CD with passwordless OIDC cloud roles',
      'Containerized Terraform IaC with encrypted remote state, multi-AZ HA, and TLS 1.3',
      'Secrets Manager & SSM config decoupling with automated rollback circuit breakers',
      'Synthetic smoke tests, architecture runbooks, and 100% repository ownership handoff',
    ],
    precedent:
      'Built cloud engineering from scratch at Hyliion (7-person team, 5M-connection architecture), led global AWS migrations across 40+ regions at Amazon, operated 40+ Kubernetes clusters at IBM, and delivered greenfield federal cloud infrastructure at Microsoft and Rebellion Defense.',
    blueprint:
      'Demonstrated directly in the unified automated infrastructure stack below—the exact Terraform, Docker, and OIDC CI/CD runway that builds and deploys this website itself.',
    preselect: 'Turnkey Cloud Platform for Your App',
  },
  containers: {
    tag: 'STAGE 01 // IMMUTABLE RUNTIME & DEVEX',
    duration: 'Typical Project: 1–3 Weeks',
    title: 'Zero-Drift Immutable Containers & Single-Command DevEx',
    summary:
      'Eliminate "works on my machine" drag and mutable snowflake servers. Every engineer—and every CI runner—builds, tests, and ships identical, hardened container artifacts with a single Makefile command and zero host toolchain drift.',
    deliverables: [
      'Multi-stage Alpine Docker builds with minimal attack surface & fast layer caching',
      'Non-root runtime execution and scan-on-push ECR vulnerability scanning + lifecycle rules',
      'Single-command Makefile automation for local build, run, logs, and smoke tests',
      'Containerized IaC runners so Terraform & CLI versions never drift across laptops',
    ],
    precedent:
      'Co-built Go automation at IBM signing 80,000+ container images in 2 hours (eliminating 80 hours of manual effort per release cycle) and standardized immutable container workflows across multiple SRE orgs.',
    blueprint:
      'Enforced in our reference stack below: developers run `make build`, `make run`, and `make smoke-test` entirely inside Docker regardless of what language or framework sits inside the application.',
    preselect: 'Bespoke Infrastructure Mission (Creds / CA / IaC)',
  },
  cicd: {
    tag: 'STAGE 02 // CONTINUOUS INTEGRATION & DELIVERY',
    duration: 'Typical Project: 2–4 Weeks',
    title: 'Decoupled CI/CD, Passwordless OIDC & Auto-Rollbacks',
    summary:
      'Replace fragile manual deploys and shared cloud keys with fast, path-filtered pipelines that validate code, verify Terraform, ship zero-downtime rolling updates, and roll back automatically if live health probes fail.',
    deliverables: [
      'Parallel PR gates: compile/lint, `terraform fmt` & `validate`, and Docker dry-run builds',
      'Decoupled `deploy-infra.yml` vs. `deploy-app.yml` workflows with path filtering',
      'GitHub Actions / GitLab OIDC federation with scoped IAM roles (zero static AWS keys)',
      'ECS/K8s rolling circuit breakers + post-deployment synthetic integration test suites',
    ],
    precedent:
      'Reduced deployment toil by 70% at Microsoft (freeing 3 engineers), accelerated AWS migrations 3x faster than peer teams at Amazon, and automated GitLab CI/CD + security scanning for AWS EKS at Rebellion Defense.',
    blueprint:
      'Our reference stack separates Terraform IAM (`GitHubActionsTFDeployRole`) from container deploys (`GitHubActionsECRDeployRole`) and verifies every rollout with automated post-deploy HTTPS probes.',
    preselect: 'Bespoke Infrastructure Mission (Creds / CA / IaC)',
  },
  iac: {
    tag: 'STAGE 03 // CLOUD INFRASTRUCTURE AS CODE',
    duration: 'Typical Project: 2–5 Weeks',
    title: 'Repeatable, Cost-Smart Terraform & Multi-AZ Cloud',
    summary:
      'Codify your entire AWS or Azure footprint in clean, modular Terraform—complete with encrypted remote state, state locking, multi-AZ load balancing, automated TLS, and pragmatic right-sizing for SMB budgets.',
    deliverables: [
      'Encrypted S3 remote state + DynamoDB concurrency locking bootstrapped via script',
      'Multi-AZ VPC, ALB (HTTP→HTTPS 301, TLS 1.3), Route 53 DNS, and ACM certificates',
      'AWS ECS Fargate, Amazon EKS, or Azure Kubernetes production cluster architectures',
      'Secrets Manager & SSM Parameter Store decoupling so config updates need zero rebuilds',
    ],
    precedent:
      'Led load balancer migrations across 40+ AWS regions at Amazon, cut multi-account AWS certificate rotations from 2 weeks to minutes via Terraform at IBM, and operated 40+ Kubernetes clusters.',
    blueprint:
      'Our reference stack provisions complete multi-AZ VPC + ALB + ECS Fargate + ECR + ACM TLS infrastructure via containerized Terraform (`make tf-bootstrap`, `make tf-plan`, `make tf-apply`) ready for any workload.',
    preselect: 'Bespoke Infrastructure Mission (Creds / CA / IaC)',
  },
  security: {
    tag: 'STAGE 04 // CREDENTIALS, INTERNAL CA & ZERO-TRUST PKI',
    duration: 'Typical Project: 1–6 Weeks',
    title: 'Legacy Credential Rotation, Internal CAs & Hardening',
    summary:
      'Tackle the high-risk security debt your team never has bandwidth to finish: rotate entrenched legacy passwords and static IAM keys, stand up an internal Certificate Authority (CA) with automated rotation, and harden clusters for audits.',
    deliverables: [
      'Zero-downtime rotation of legacy passwords, service accounts & static cloud keys',
      'Internal CA / PKI & mTLS infrastructure with automated cert rotation and expiry alerts',
      'Hand-vetted OIDC trust policies, least-privilege IAM, and strict Security Group isolation',
      'NSA-hardened Kubernetes and GovCloud / IL5 compliance evidence automation',
    ],
    precedent:
      'Directed a 9-month IAM migration securing 2,000+ credentials across 6 teams at Amazon (3x peer velocity); deployed greenfield CA/RA trust infra at Microsoft (patented); built OpenSSL PKI at Hyliion; cut AWS cert rotations from 2 weeks to minutes at IBM.',
    blueprint:
      'Our reference stack hand-crafts OIDC trust boundaries, locks container ingress strictly to the ALB Security Group, injects secrets solely at runtime via Secrets Manager, and enforces TLS 1.3 everywhere.',
    preselect: 'Bespoke Infrastructure Mission (Creds / CA / IaC)',
  },
  observability: {
    tag: 'STAGE 05 // OBSERVABILITY, PROCESS & IMMUTABLE RESILIENCE',
    duration: 'Typical Project: 2–6 Weeks',
    title: 'Lower MTTD & MTTR Without Adding "Magic" SRE Tool Bloat',
    summary:
      'Buying another shiny observability SaaS rarely fixes slow incident response. We tune the extant observability platforms you already run—sharpening alerting, operational process, and the immutable deployment layer so your team detects issues faster and mitigates them cleanly.',
    deliverables: [
      'Audit and refine your existing observability stack to eliminate alert fatigue and blind spots',
      'Harden the immutable build/deploy layer so rollbacks take seconds instead of war-room hours',
      'Align SLOs, synthetic health probes, and incident-response runbooks to cut MTTD & MTTR',
      'Consolidate fragmented monitoring/load-test agents and eliminate recurring operational toil',
    ],
    precedent:
      'Consolidated multi-vendor monitoring and load generation into a single scalable Go agent at IBM, enabled zero-SLO-impact Kubernetes migrations at Microsoft, and eliminated certificate-expiration downtime through automated mTLS monitoring at Rebellion Defense.',
    blueprint:
      'Demonstrated in our reference stack through deterministic `/healthz` & `/readyz` probes, ECS deployment circuit breakers with automatic rollback, structured telemetry, and automated post-deploy synthetic verification.',
    preselect: 'Observability & Incident Velocity (MTTD/MTTR)',
  },
};

document.addEventListener('DOMContentLoaded', () => {
  applySiteConfig();
  initMobileNav();
  initBuildChainExplorer();
  initBlueprintTabs();
  initCareerFilters();
  initPreselectButtons();
  initMissionBriefForm();
});

function applySiteConfig() {
  document.querySelectorAll('[data-brand-name]').forEach((el) => {
    el.textContent = SITE_CONFIG.brandName;
  });
  document.querySelectorAll('[data-brand-prefix]').forEach((el) => {
    el.textContent = SITE_CONFIG.brandPrefix;
  });
  document.querySelectorAll('[data-brand-main]').forEach((el) => {
    el.textContent = SITE_CONFIG.brandMain;
  });
  document.querySelectorAll('[data-brand-tagline]').forEach((el) => {
    el.textContent = SITE_CONFIG.tagline;
  });
  document.querySelectorAll('[data-contact-email]').forEach((el) => {
    el.textContent = SITE_CONFIG.contactEmail;
  });
  document.querySelectorAll('[data-repo-link]').forEach((el) => {
    el.setAttribute('href', SITE_CONFIG.repoUrl);
  });
  document.querySelectorAll('[data-linkedin-link]').forEach((el) => {
    el.setAttribute('href', SITE_CONFIG.linkedinUrl);
  });
  document.title = `${SITE_CONFIG.brandName} | Infrastructure, Platform & Cloud Engineering Consulting`;
}

function initMobileNav() {
  const btn = document.getElementById('mobileMenuBtn');
  const drawer = document.getElementById('mobileDrawer');
  if (!btn || !drawer) return;

  btn.addEventListener('click', () => {
    const isOpen = !drawer.hidden;
    drawer.hidden = isOpen;
    btn.setAttribute('aria-expanded', String(!isOpen));
  });

  drawer.querySelectorAll('a').forEach((link) => {
    link.addEventListener('click', () => {
      drawer.hidden = true;
      btn.setAttribute('aria-expanded', 'false');
    });
  });
}

function initBuildChainExplorer() {
  const nodes = document.querySelectorAll('.pipeline-node');
  const stageTag = document.getElementById('stageTag');
  const stageDuration = document.getElementById('stageDuration');
  const stageTitle = document.getElementById('stageTitle');
  const stageSummary = document.getElementById('stageSummary');
  const stageDeliverables = document.getElementById('stageDeliverables');
  const stagePrecedent = document.getElementById('stagePrecedent');
  const stageBlueprint = document.getElementById('stageBlueprint');
  const stageCta = document.getElementById('stageCta');

  if (!nodes.length || !stageTitle) return;

  const renderStage = (key) => {
    const data = BUILD_CHAIN_STAGES[key];
    if (!data) return;

    stageTag.textContent = data.tag;
    stageDuration.textContent = data.duration;
    stageTitle.textContent = data.title;
    stageSummary.textContent = data.summary;
    stagePrecedent.textContent = data.precedent;
    stageBlueprint.textContent = data.blueprint;
    stageCta.setAttribute('data-preselect', data.preselect);

    stageDeliverables.innerHTML = '';
    data.deliverables.forEach((item) => {
      const li = document.createElement('li');
      li.textContent = item;
      stageDeliverables.appendChild(li);
    });
  };

  nodes.forEach((node) => {
    node.addEventListener('click', () => {
      nodes.forEach((n) => {
        n.classList.remove('active');
        n.setAttribute('aria-selected', 'false');
      });
      node.classList.add('active');
      node.setAttribute('aria-selected', 'true');
      renderStage(node.dataset.stage);
    });
  });
}

function initBlueprintTabs() {
  document.querySelectorAll('.blueprint-card').forEach((card) => {
    const tabs = card.querySelectorAll('.bp-tab');
    const panes = card.querySelectorAll('.bp-pane');

    tabs.forEach((tab) => {
      tab.addEventListener('click', () => {
        const target = tab.dataset.tab;
        tabs.forEach((t) => {
          t.classList.remove('active');
          t.setAttribute('aria-selected', 'false');
        });
        panes.forEach((p) => {
          p.classList.toggle('active', p.dataset.pane === target);
        });
        tab.classList.add('active');
        tab.setAttribute('aria-selected', 'true');
      });
    });
  });
}

function initCareerFilters() {
  const chips = document.querySelectorAll('.filter-chip');
  const items = document.querySelectorAll('#careerTimeline .timeline-item');
  if (!chips.length || !items.length) return;

  chips.forEach((chip) => {
    chip.addEventListener('click', () => {
      const filter = chip.dataset.filter;
      chips.forEach((c) => c.classList.remove('active'));
      chip.classList.add('active');

      items.forEach((item) => {
        const tags = (item.dataset.tags || '').split(' ');
        const visible = filter === 'all' || tags.includes(filter);
        item.classList.toggle('hidden', !visible);
      });
    });
  });
}

function initPreselectButtons() {
  const select = document.getElementById('engagementType');
  if (!select) return;

  document.querySelectorAll('[data-preselect]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const value = btn.getAttribute('data-preselect');
      if (value) {
        select.value = value;
      }
    });
  });
}

function initMissionBriefForm() {
  const form = document.getElementById('missionBriefForm');
  const submitBtn = document.getElementById('submitBriefBtn');
  const copyBtn = document.getElementById('copyBriefBtn');
  const feedback = document.getElementById('formFeedback');
  if (!form) return;

  const setFeedback = (message, isError = false) => {
    feedback.textContent = message;
    feedback.classList.toggle('is-error', isError);
  };

  const collectPayload = () => {
    const name = (document.getElementById('clientName').value || '').trim();
    const email = (document.getElementById('clientEmail').value || '').trim();
    const company = (document.getElementById('clientCompany').value || '').trim();
    const engagement = document.getElementById('engagementType').value;
    const notes = (document.getElementById('projectNotes').value || '').trim();
    const website = (document.getElementById('clientWebsite')?.value || '').trim();
    const focusAreas = Array.from(document.querySelectorAll('#focusAreas input:checked')).map((el) => el.value);

    return { name, email, company, engagement, focusAreas, notes, website };
  };

  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    const payload = collectPayload();

    if (payload.name.length < 2) {
      setFeedback('Please enter your name.', true);
      document.getElementById('clientName').focus();
      return;
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(payload.email)) {
      setFeedback('Please enter a valid work email address so we can reply.', true);
      document.getElementById('clientEmail').focus();
      return;
    }
    if (payload.notes.length < 10) {
      setFeedback('Please share a brief description of your project or timeline (at least 10 characters).', true);
      document.getElementById('projectNotes').focus();
      return;
    }

    const originalLabel = submitBtn.textContent;
    submitBtn.disabled = true;
    submitBtn.textContent = 'Sending Brief...';
    setFeedback('Submitting inquiry...');

    try {
      const response = await fetch(SITE_CONFIG.contactEndpoint, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });
      const data = await response.json().catch(() => ({}));

      if (!response.ok) {
        setFeedback(data.error || 'Unable to submit right now. Please try again shortly.', true);
        return;
      }

      setFeedback(data.message || `Mission brief sent to ${SITE_CONFIG.contactEmail}. We will follow up shortly.`);
      form.reset();
    } catch {
      setFeedback('Network error submitting your brief. Please check your connection and retry.', true);
    } finally {
      submitBtn.disabled = false;
      submitBtn.textContent = originalLabel;
    }
  });

  if (copyBtn) {
    copyBtn.addEventListener('click', async () => {
      const p = collectPayload();
      const summary = [
        `Organization: ${SITE_CONFIG.brandName} (${SITE_CONFIG.contactEmail})`,
        `Name: ${p.name || 'Not specified'}`,
        `Email: ${p.email || 'Not specified'}`,
        `Company / Role: ${p.company || 'Not specified'}`,
        `Engagement: ${p.engagement}`,
        `Focus Areas: ${p.focusAreas.length ? p.focusAreas.join(', ') : 'Full build-chain assessment'}`,
        ``,
        `Project Context:`,
        p.notes || 'Not specified',
      ].join('\n');

      try {
        await navigator.clipboard.writeText(summary);
        setFeedback('Mission brief summary copied to clipboard.');
      } catch {
        setFeedback('Clipboard access is unavailable in this browser context.', true);
      }
    });
  }
}
