def sharedPipelinesVersion = env.SHARED_JENKINS_PIPELINES_VERSION ?: 'feat/provision-maven-settings'
def runIntegrationTests = env.BRANCH_NAME != 'main'
def testProject = 'config-server-ci'

library "shared-jenkins-pipelines@${sharedPipelinesVersion}"

def integrationTestParams = [
    string(name: 'SHARED_JENKINS_PIPELINES_VERSION', value: sharedPipelinesVersion),
    string(name: 'APPLICATION_VERSIONS_REF', value: env.APPLICATION_VERSIONS_REF ?: 'main'),
    string(name: 'MAX_ALLOWED_TEST_FAILURES', value: '0'),
    string(name: 'DEPLOY_MODE', value: 'compose'),
    // application-versions/stacks/config-server-ci/stack-ref.txt pins the exact
    // topology commit; do not override it with a moving branch name.
    string(name: 'STACK_NAME_OVERRIDE', value: testProject),
]

if (env.CHANGE_BRANCH) {
    env.BRANCH_NAME = env.CHANGE_BRANCH
}

springBootDockerCiPipeline(
    runIntegrationTests: runIntegrationTests,
    integrationTestJob: 'deployAndRunIntegrationTests',
    integrationTestParams: integrationTestParams,
    useStackDeploymentForTests: true,
    sourceRepo: 'Offbeat-IoT/config-server',
    stackMembershipVersion: 'main',
    runCanaryDeploy: false,
    runProductionDeploy: false,
    // Config Server now runs on tools1 (aarch64) as well as the x86 build/production
    // hosts, so the image must be published for both architectures.
    platform: 'linux/amd64,linux/arm64'
)
