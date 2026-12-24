package sample.action;

import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;

import org.apache.struts.action.Action;
import org.apache.struts.action.ActionForm;
import org.apache.struts.action.ActionForward;
import org.apache.struts.action.ActionMapping;

/**
 * Hello画面のアクションクラス。
 */
public class HelloAction extends Action {

    /**
     * Hello画面の表示処理を行う。
     */
    @Override
    public ActionForward execute(
            ActionMapping mapping,
            ActionForm form,
            HttpServletRequest request,
            HttpServletResponse response) throws Exception {

        // 画面表示用のメッセージを設定する。
        request.setAttribute("message", "Hello Struts 1!");

        // 遷移先の画面を返却する。
        return mapping.findForward("success");
    }
}