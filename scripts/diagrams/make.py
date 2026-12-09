"""Generates the repo's draw.io diagrams (uncompressed XML, Azure2 icons + Terraform/GitHub logos).

The .drawio files in docs/diagrams open and edit normally in draw.io; this script is only a way to
regenerate them consistently. See scripts/diagrams/README.md.
"""
import sys
from xml.sax.saxutils import escape, quoteattr

sys.path.insert(0, __file__.rsplit('/', 1)[0])
from logos import GITHUB, TERRAFORM  # noqa: E402

AZ = 'img/lib/azure2/'
ICONS = {
    'service_bus': AZ + 'integration/Service_Bus.svg',
    'function': AZ + 'compute/Function_Apps.svg',
    'plan': AZ + 'app_services/App_Service_Plans.svg',
    'storage': AZ + 'storage/Storage_Accounts.svg',
    'key_vault': AZ + 'security/Key_Vaults.svg',
    'app_insights': AZ + 'devops/Application_Insights.svg',
    'log_analytics': AZ + 'management_governance/Log_Analytics_Workspaces.svg',
    'devops': AZ + 'devops/Azure_DevOps.svg',
    'app_registration': AZ + 'identity/App_Registrations.svg',
    'managed_identity': AZ + 'identity/Managed_Identities.svg',
    'entra': AZ + 'identity/Azure_Active_Directory.svg',
    'group': AZ + 'identity/Groups.svg',
    'resource_group': AZ + 'general/Resource_Groups.svg',
    'subscription': AZ + 'general/Subscriptions.svg',
    'vnet': AZ + 'networking/Virtual_Networks.svg',
    'subnet': AZ + 'networking/Subnet.svg',
    'nsg': AZ + 'networking/Network_Security_Groups.svg',
    'route_table': AZ + 'networking/Route_Tables.svg',
    'firewall': AZ + 'networking/Firewalls.svg',
    'vpn_gateway': AZ + 'networking/Virtual_Network_Gateways.svg',
    'dns_resolver': AZ + 'networking/DNS_Private_Resolver.svg',
    'dns_zone': AZ + 'networking/DNS_Zones.svg',
    'private_endpoint': AZ + 'networking/Private_Endpoint.svg',
    'terraform': 'data:image/svg+xml,' + TERRAFORM,
    'github': 'data:image/svg+xml,' + GITHUB,
}

FONT = 'fontFamily=Helvetica;fontSize=12;fontColor=#1F2937;'


class Diagram:
    def __init__(self, name):
        self.name, self.cells, self.n = name, [], 2

    def _id(self):
        self.n += 1
        return f'c{self.n}'

    def icon(self, key, x, y, label, size=48, parent='1', right=False, top=False, left=False):
        i = self._id()
        pos = ('labelPosition=right;verticalLabelPosition=middle;align=left;verticalAlign=middle;' if right
               else 'labelPosition=left;verticalLabelPosition=middle;align=right;verticalAlign=middle;' if left
               else 'align=center;verticalLabelPosition=top;verticalAlign=bottom;' if top
               else 'align=center;verticalLabelPosition=bottom;verticalAlign=top;')
        style = f'image;aspect=fixed;html=1;points=[];{pos}image={ICONS[key]};{FONT}'
        self.cells.append(f'<mxCell id="{i}" value={quoteattr(label)} style="{escape(style)}" vertex="1" parent="{parent}">'
                          f'<mxGeometry x="{x}" y="{y}" width="{size}" height="{size}" as="geometry"/></mxCell>')
        return i

    def box(self, x, y, w, h, label, fill='#F3F4F6', stroke='#9CA3AF', dashed=False, rounded=True,
            align='center', valign='middle', bold=False, size=12, parent='1'):
        i = self._id()
        style = (f'rounded={int(rounded)};arcSize=6;whiteSpace=wrap;html=1;fillColor={fill};strokeColor={stroke};'
                 f'dashed={int(dashed)};align={align};verticalAlign={valign};spacing=8;'
                 f'fontStyle={1 if bold else 0};{FONT}fontSize={size};')
        self.cells.append(f'<mxCell id="{i}" value={quoteattr(label)} style="{style}" vertex="1" parent="{parent}">'
                          f'<mxGeometry x="{x}" y="{y}" width="{w}" height="{h}" as="geometry"/></mxCell>')
        return i

    def text(self, x, y, w, h, label, size=12, bold=False, align='left', color='#374151'):
        i = self._id()
        style = (f'text;html=1;whiteSpace=wrap;align={align};verticalAlign=middle;fontStyle={1 if bold else 0};'
                 f'fontFamily=Helvetica;fontSize={size};fontColor={color};')
        self.cells.append(f'<mxCell id="{i}" value={quoteattr(label)} style="{style}" vertex="1" parent="1">'
                          f'<mxGeometry x="{x}" y="{y}" width="{w}" height="{h}" as="geometry"/></mxCell>')
        return i

    def edge(self, a, b, label='', dashed=False, color='#4B5563', exit=None, entry=None):
        i = self._id()
        style = (f'edgeStyle=orthogonalEdgeStyle;rounded=1;html=1;endArrow=block;endFill=1;strokeWidth=1.5;'
                 f'strokeColor={color};dashed={int(dashed)};{FONT}fontSize=11;labelBackgroundColor=#FFFFFF;')
        if exit:
            style += f'exitX={exit[0]};exitY={exit[1]};exitDx=0;exitDy=0;'
        if entry:
            style += f'entryX={entry[0]};entryY={entry[1]};entryDx=0;entryDy=0;'
        self.cells.append(f'<mxCell id="{i}" value={quoteattr(label)} style="{style}" edge="1" parent="1" source="{a}" target="{b}">'
                          f'<mxGeometry relative="1" as="geometry"/></mxCell>')
        return i

    def xml(self):
        body = ''.join(self.cells)
        return (f'<mxfile host="drawio" type="device"><diagram id="{self.name}" name="{self.name}">'
                f'<mxGraphModel dx="1200" dy="800" grid="1" gridSize="10" guides="1" tooltips="1" connect="1" arrows="1" '
                f'fold="1" page="0" pageScale="1" math="0" shadow="0"><root><mxCell id="0"/><mxCell id="1" parent="0"/>'
                f'{body}</root></mxGraphModel></diagram></mxfile>\n')


def pipelines_flow():
    d = Diagram('terraform-pipelines')
    d.text(20, 10, 900, 30, 'Terraform deployment pipelines: GitHub Actions and Azure DevOps', size=16, bold=True)

    gh = d.icon('github', 40, 70, 'GitHub Actions<br>terraform-deploy.yml', 44)
    ado = d.icon('devops', 40, 150, 'Azure DevOps<br>stages.yml', 44)
    build = d.box(190, 110, 110, 50, 'Build<br>dotnet publish', fill='#E0E7FF', stroke='#6366F1')
    d.edge(gh, build)
    d.edge(ado, build)

    x = 340
    prev = build
    for env in ['dev', 'tst', 'acc', 'prd']:
        lane = d.box(x, 60, 200, 120, '', fill='#FFFFFF', stroke='#D1D5DB', dashed=True)
        d.text(x + 8, 64, 100, 20, env, size=13, bold=True)
        plan = d.icon('terraform', x + 16, 100, 'plan', 40)
        appr = d.box(x + 78, 104, 40, 32, '&#10003;', fill='#FEF3C7', stroke='#D97706', bold=True)
        apply_ = d.icon('terraform', x + 140, 100, 'apply<br>+ deploy code', 40)
        d.edge(prev, plan)
        d.edge(plan, appr)
        d.edge(appr, apply_)
        prev = apply_
        x += 230

    state = d.icon('storage', 470, 230, 'State<br>Storage account (Entra auth)', 48)
    idp = d.icon('app_registration', 640, 230, 'App registration<br>federated credentials (OIDC)', 48)
    rg = d.icon('resource_group', 830, 230, 'Workload resources<br>per environment', 48)
    fn = d.icon('function', 1010, 230, 'Function apps<br>zip deploy', 48)
    d.text(20, 240, 420, 80,
           '<b>Plan</b>: init, validate, plan -out=tfplan, plan file as artifact<br>'
           '<b>Approve</b>: GitHub Environment / Azure DevOps Environment<br>'
           '<b>Apply</b>: terraform apply tfplan, terraform output -json<br>'
           '<b>Deploy code</b>: app names from terraform outputs', size=12)
    d.edge(idp, state, dashed=True, color='#6B7280')
    d.edge(idp, rg, 'Contributor', dashed=True, color='#6B7280')
    d.edge(rg, fn, dashed=True, color='#6B7280')
    return d


def integration_platform():
    d = Diagram('integration-platform')
    d.text(20, 10, 900, 30, 'Integration platform example and Service Bus load test', size=16, bold=True)

    d.box(20, 50, 900, 190, 'shared (integration_landing_zone)', fill='#EFF6FF', stroke='#93C5FD', align='left', valign='top', bold=True)
    sb = d.icon('service_bus', 330, 150, 'Service Bus: topic orders<br>subscription orders-subscriber<br>filter source = webshop', 56, top=True)
    d.icon('key_vault', 690, 130, 'Key Vault<br>(RBAC)', 48)
    d.icon('log_analytics', 770, 130, 'Log<br>Analytics', 48)
    d.icon('managed_identity', 850, 130, 'Workload<br>identity', 48)

    d.box(940, 50, 220, 190, 'workload (workload_base)', fill='#F0FDF4', stroke='#86EFAC', align='left', valign='top', bold=True)
    d.icon('plan', 1026, 130, 'App Service plan, hosts both apps<br>B1 dev/tst, P1v3 acc/prd', 48)

    d.box(20, 270, 1140, 240, 'application (function_app_stack x2)', fill='#FFF7ED', stroke='#FDBA74', align='left', valign='top', bold=True)
    load = d.box(40, 340, 150, 50, 'servicebus-load.sh<br>POST /api/orders?count=N', fill='#FFFFFF', stroke='#9CA3AF', size=10)
    pub = d.icon('function', 232, 338, 'Publisher<br>HTTP trigger', 52)
    sub = d.icon('function', 560, 338, 'Subscriber<br>Service Bus trigger', 52)
    tbl = d.icon('storage', 960, 340, 'Table processedorders<br>latency per order', 48)
    kv2 = d.icon('key_vault', 400, 440, 'own Key Vault', 40, right=True)
    ai = d.icon('app_insights', 720, 440, 'App Insights<br>p50 / p95 / p99', 40, right=True)

    d.edge(load, pub, 'HTTP')
    d.edge(pub, sb, 'Data Sender<br>(topic only)', exit=(0.5, 0), entry=(0, 0.5))
    d.edge(sb, sub, 'Data Receiver<br>(subscription only)', exit=(1, 0.5), entry=(0.5, 0))
    d.edge(sub, tbl, 'Table Data Contributor')
    d.edge(sub, kv2, dashed=True, color='#6B7280', exit=(0, 0.5), entry=(0.5, 0))
    d.edge(sub, ai, dashed=True, color='#6B7280', exit=(1, 0.9), entry=(0.5, 0))
    return d


def identity_setup():
    d = Diagram('pipeline-identity')
    d.text(20, 10, 900, 30, 'Pipeline identity: OIDC / workload identity federation, no secrets', size=16, bold=True)

    gh = d.box(20, 60, 260, 150, '', fill='#F9FAFB', stroke='#D1D5DB')
    d.icon('github', 36, 76, '', 36)
    d.text(80, 76, 190, 36, '<b>GitHub repository</b>', size=13)
    d.text(36, 120, 240, 80, 'Environment <b>dev-plan</b><br>subject repo:OWNER/REPO:environment:dev-plan<br><br>'
           'Environment <b>dev</b> (reviewers)<br>subject repo:OWNER/REPO:environment:dev', size=10)

    ado = d.box(20, 240, 260, 150, '', fill='#F9FAFB', stroke='#D1D5DB')
    d.icon('devops', 36, 256, '', 36)
    d.text(80, 256, 190, 36, '<b>Azure DevOps project</b>', size=13)
    d.text(36, 300, 240, 60, 'ARM service connection<br><b>Workload identity federation</b><br>subject sc://ORG/PROJECT/CONNECTION', size=10)

    d.box(340, 60, 270, 330, 'Microsoft Entra ID', fill='#EFF6FF', stroke='#93C5FD', align='left', valign='top', bold=True)
    app = d.icon('app_registration', 450, 170, 'App registration<br>sp-iac-dev', 52)
    d.text(380, 260, 225, 110, '<b>Federated credentials</b><br>'
           'issuer token.actions.githubusercontent.com<br>&nbsp;&nbsp;subject ...environment:dev-plan<br>'
           '&nbsp;&nbsp;subject ...environment:dev<br>'
           'issuer vstoken.dev.azure.com/ORG-ID<br>&nbsp;&nbsp;subject sc://ORG/PROJECT/CONNECTION<br>'
           'audience api://AzureADTokenExchange<br>No client secret, no certificate', size=10)

    d.box(670, 60, 330, 330, 'Azure subscription (dev)', fill='#F0FDF4', stroke='#86EFAC', align='left', valign='top', bold=True)
    st = d.icon('storage', 720, 100, 'State storage, container tfstate<br>Storage Blob Data Contributor', 48, right=True)
    s = d.icon('subscription', 720, 230, 'Subscription<br>Contributor +<br>RBAC Administrator*', 48, right=True)
    rg = d.icon('resource_group', 724, 300, 'rg-*-dev-weu, created by Terraform', 40, right=True)
    d.text(685, 352, 310, 30, '* limited to the roles the modules assign (condition on role IDs)', size=9)

    d.edge(gh, app, 'OIDC token', exit=(1, 0.5), entry=(0, 0.3))
    d.edge(ado, app, 'OIDC token', exit=(1, 0.5), entry=(0, 0.7))
    d.edge(app, st, 'access token', exit=(1, 0.3), entry=(0, 0.5))
    d.edge(app, s, exit=(1, 0.7), entry=(0, 0.5))
    d.edge(s, rg, dashed=True, color='#6B7280', exit=(0.5, 1), entry=(0.5, 0))
    return d


def _network_frame(d, title, subtitle):
    d.text(20, 10, 1180, 30, title, size=16, bold=True)
    d.text(20, 38, 1180, 22, subtitle, size=12, color='#6B7280')

    d.box(20, 70, 210, 440, 'hub (optional, owned by the platform team)', fill='#F9FAFB', stroke='#9CA3AF',
          dashed=True, align='left', valign='top', bold=True, size=11)
    hub = d.icon('vnet', 101, 110, 'Hub VNet', 48)
    d.icon('firewall', 101, 210, 'Azure Firewall<br>(or NVA)', 48)
    d.icon('vpn_gateway', 101, 310, 'VPN / ExpressRoute<br>gateway', 48)
    d.icon('dns_resolver', 101, 410, 'DNS Private Resolver', 48)

    spoke = d.box(270, 70, 600, 440, 'spoke VNet: integration_network', fill='#EFF6FF', stroke='#93C5FD',
                  align='left', valign='top', bold=True)
    d.icon('vnet', 820, 78, '', 36)
    d.edge(hub, spoke, 'peering', exit=(1, 0.5), entry=(0, 0.145))
    return hub, spoke


def network_service_endpoints():
    d = Diagram('integration-network-service-endpoints')
    _network_frame(d, 'Integration network, option A: VNet integration + service endpoints',
                   'network_mode = "service_endpoints": the services keep a public endpoint, but their firewalls only let the app subnet in')

    d.box(290, 130, 400, 250, 'snet-app  /26<br>delegation Microsoft.Web/serverFarms', fill='#FFFFFF', stroke='#60A5FA',
          align='left', valign='top', size=11)
    d.icon('nsg', 640, 140, '', 32)
    d.icon('plan', 320, 220, 'App Service plan', 44)
    pub = d.icon('function', 470, 190, 'Publisher', 44)
    sub = d.icon('function', 470, 290, 'Subscriber', 44)
    d.box(560, 400, 290, 95, '<b>Service endpoints on snet-app</b><br>Microsoft.ServiceBus, Microsoft.Storage, Microsoft.KeyVault.'
          ' Traffic keeps its private source address on the Azure backbone.',
          fill='#FFFFFF', stroke='#D1D5DB', align='left', valign='top', size=11)
    d.icon('route_table', 300, 420, 'optional route table<br>0.0.0.0/0 to the hub firewall', 36, right=True)

    d.box(910, 70, 290, 440, 'PaaS (public endpoint + firewall)', fill='#FFF7ED', stroke='#FDBA74',
          align='left', valign='top', bold=True)
    sb = d.icon('service_bus', 940, 130, 'Service Bus Premium<br>default Deny, allow snet-app', 48, right=True)
    kv = d.icon('key_vault', 940, 230, 'Key Vault<br>default Deny, allow snet-app', 48, right=True)
    st = d.icon('storage', 940, 330, 'Storage (per app)<br>default Deny, allow snet-app', 48, right=True)
    d.edge(pub, sb, 'service endpoint', color='#2563EB', exit=(1, 0.5), entry=(0, 0.3))
    d.edge(pub, kv, '', color='#2563EB', exit=(1, 0.5), entry=(0, 0.5))
    d.edge(sub, st, '', color='#2563EB', exit=(1, 0.5), entry=(0, 0.5))
    d.edge(sub, sb, '', color='#2563EB', exit=(1, 0.3), entry=(0, 0.7))
    return d


def network_private_endpoints():
    d = Diagram('integration-network-private-endpoints')
    _network_frame(d, 'Integration network, option B: VNet integration + private endpoints + private DNS',
                   'network_mode = "private_endpoints": services get a private IP in the spoke and public access is turned off')

    d.box(290, 130, 250, 260, 'snet-app  /26<br>delegation Microsoft.Web/serverFarms', fill='#FFFFFF', stroke='#60A5FA',
          align='left', valign='top', size=11)
    d.icon('nsg', 490, 140, '', 32)
    d.icon('plan', 310, 220, 'App Service plan', 44)
    pub = d.icon('function', 430, 190, 'Publisher', 44)
    d.icon('function', 430, 290, 'Subscriber', 44)

    pes = d.box(580, 130, 270, 260, 'snet-private-endpoints  /26', fill='#FFFFFF', stroke='#60A5FA',
                align='left', valign='top', size=11)
    d.icon('nsg', 800, 140, '', 32)
    pe_sb = d.icon('private_endpoint', 780, 180, 'namespace', 36, left=True)
    pe_kv = d.icon('private_endpoint', 780, 240, 'vault', 36, left=True)
    pe_st = d.icon('private_endpoint', 780, 300, 'blob / queue / table', 36, left=True)
    pe_fn = d.icon('private_endpoint', 780, 360, 'sites (app inbound)', 36, left=True)
    d.icon('route_table', 300, 420, 'optional route table<br>0.0.0.0/0 to the hub firewall', 36, right=True)
    d.icon('dns_zone', 580, 420, 'Private DNS zones privatelink.*<br>linked to the spoke (and hub),<br>A records from each endpoint', 40, right=True)

    d.box(910, 70, 290, 440, 'PaaS (public access off)', fill='#FFF7ED', stroke='#FDBA74',
          align='left', valign='top', bold=True)
    sb = d.icon('service_bus', 940, 176, 'Service Bus Premium', 44, right=True)
    kv = d.icon('key_vault', 940, 236, 'Key Vault', 44, right=True)
    st = d.icon('storage', 940, 296, 'Storage (per app)', 44, right=True)
    fn = d.icon('function', 940, 356, 'Function Apps', 44, right=True)

    d.edge(pub, pes, 'VNet integration<br>route all', color='#2563EB', exit=(1, 0.5), entry=(0, 0.35))
    d.edge(pe_sb, sb, 'Private Link', color='#2563EB', exit=(1, 0.5), entry=(0, 0.5))
    d.edge(pe_kv, kv, '', color='#2563EB', exit=(1, 0.5), entry=(0, 0.5))
    d.edge(pe_st, st, '', color='#2563EB', exit=(1, 0.5), entry=(0, 0.5))
    d.edge(pe_fn, fn, '', color='#2563EB', exit=(1, 0.5), entry=(0, 0.5))
    return d


def role_assignment_by_pipelines():
    d = Diagram('role-assignment-by-pipelines')
    d.text(20, 10, 1160, 30, 'Role assignment by the pipelines: constrained delegation (Constrain roles and principal types)',
           size=16, bold=True)

    # Pipelines and identity
    d.box(20, 60, 250, 420, '', fill='#F9FAFB', stroke='#D1D5DB')
    gh = d.icon('github', 40, 80, '', 36)
    d.text(84, 80, 180, 36, '<b>GitHub Actions</b><br>env &lt;env&gt;: reviewers, main only', size=10)
    ado = d.icon('devops', 40, 140, '', 36)
    d.text(84, 140, 180, 36, '<b>Azure DevOps</b><br>approval, prd only from main', size=10)
    app = d.icon('app_registration', 115, 250, 'Pipeline identity (one per env)<br>workload identity federation<br>no secret, no certificate', 52)
    d.edge(gh, app, 'OIDC', exit=(0, 0.5), entry=(0, 0.3))
    d.edge(ado, app, '', exit=(0.5, 1), entry=(0.5, 0))
    d.text(36, 380, 230, 90, '<b>Roles of the identity</b><br>Contributor on its subscription<br>'
           'Storage Blob Data Contributor on tfstate<br>RBAC Administrator <b>with condition</b><br>No Graph permissions', size=10)

    # Condition
    d.box(320, 60, 330, 420, 'Condition on RBAC Administrator', fill='#F5F3FF', stroke='#A78BFA', align='left',
          valign='top', bold=True)
    cond = d.box(340, 100, 290, 170,
                 '<b>Add and remove assignments only</b><br>'
                 'for the 8 roles of the role catalogue<br>'
                 'Service Bus Data Sender / Receiver<br>Key Vault Secrets User / Officer<br>'
                 'Storage Blob Data Owner, Queue + Table<br>Data Contributor, Monitoring Metrics Publisher<br><br>'
                 '<b>to</b> Group or ServicePrincipal', fill='#FFFFFF', stroke='#A78BFA', size=10, align='left')
    d.box(340, 290, 290, 80, '<b>Refused by Azure</b><br>Owner, Contributor, User Access Administrator,<br>'
          'RBAC Administrator, any other role<br>any role for a single User', fill='#FEF2F2', stroke='#FCA5A5', size=10,
          align='left')
    d.text(340, 380, 290, 90, 'Built from roles.json by scripts/setup/delegate-role-assignments.sh. '
           'The modules check the same catalogue at terraform plan. Only Owner or User Access '
           'Administrator can change the condition.', size=10)
    d.edge(app, cond, 'roleAssignments/write<br>roleAssignments/delete', exit=(1, 0.5), entry=(0, 0.5))

    # Resources in the environment's subscription
    d.box(700, 60, 520, 420, 'Subscription of the environment', fill='#F0FDF4', stroke='#86EFAC', align='left',
          valign='top', bold=True)
    mi = d.icon('function', 730, 130, 'Function App<br>system-assigned identity', 48)
    grp = d.icon('group', 730, 330, 'Team group<br>(per environment)', 48)
    sb = d.icon('service_bus', 960, 100, 'Topic: Data Sender<br>Subscription: Data Receiver', 44, right=True)
    kv = d.icon('key_vault', 960, 200, 'Own vault (RBAC model)<br>Secrets User', 44, right=True)
    st = d.icon('storage', 960, 290, 'Own storage account<br>Blob Data Owner, Queue + Table', 44, right=True)
    kv2 = d.icon('key_vault', 960, 390, 'Vault<br>Secrets Officer', 44, right=True)
    d.edge(cond, mi, 'one resource<br>per assignment', exit=(1, 0.3), entry=(0, 0.5), color='#7C3AED')
    d.edge(cond, grp, '', exit=(1, 0.8), entry=(0, 0.5), color='#7C3AED')
    d.edge(mi, sb, '', exit=(1, 0.3), entry=(0, 0.5), color='#16A34A')
    d.edge(mi, kv, '', exit=(1, 0.5), entry=(0, 0.5), color='#16A34A')
    d.edge(mi, st, '', exit=(1, 0.7), entry=(0, 0.5), color='#16A34A')
    d.edge(grp, kv2, '', exit=(1, 0.5), entry=(0, 0.5), color='#16A34A')
    return d


if __name__ == '__main__':
    out = sys.argv[1]
    for d in (pipelines_flow(), integration_platform(), identity_setup(), network_service_endpoints(),
              network_private_endpoints(), role_assignment_by_pipelines()):
        open(f'{out}/{d.name}.drawio', 'w').write(d.xml())
        print(d.name)
